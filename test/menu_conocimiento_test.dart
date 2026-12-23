import 'package:conocimiento_app_mobile/screens/ajustes_screen.dart';
import 'package:conocimiento_app_mobile/screens/como_funciona_screen.dart';
import 'package:conocimiento_app_mobile/screens/menu_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

Future<Montaje> _abrir(WidgetTester tester, {bool invitado = false}) async {
  SharedPreferences.setMockInitialValues({
    if (invitado) 'proveedorAuth': ApiServiceCore.proveedorInvitado,
  });
  final m = Montaje();
  await tester.pumpWidget(
    m.app(
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            key: const ValueKey('abrir_menu'),
            onPressed: () =>
                abrirMenuConocimiento(context, usuarioId: 42, alturaBarra: 80),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const ValueKey('abrir_menu')));
  await asentar(tester);
  return m;
}

Future<void> _tocar(WidgetTester tester, String texto) async {
  await tester.tap(find.text(texto));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _volver(WidgetTester tester) async {
  nordayNavigatorKey.currentState!.pop();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _reabrir(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('abrir_menu')));
  await asentar(tester);
}

void main() {
  // Las pantallas del core piden a la red: un cliente que da 404, puesto antes
  // de que nadie use `ApiServiceCore.cliente`.
  http.runWithClient(
    () => ApiServiceCore.cliente,
    () => MockClient((_) async => http.Response('{}', 404)),
  );

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (_) async => null,
        );
  });

  testWidgets('están todas las entradas, en su orden', (tester) async {
    pantalla(tester, tamano: const Size(400, 900));
    await _abrir(tester);
    final t = await textos();
    final core = await NordayCoreLocalizations.delegate.load(
      const Locale('es'),
    );

    final textos0 = [
      core.aparienciaTitulo,
      core.tiendaTitulo,
      core.logrosTitulo,
      t.ajustesTitulo,
      core.perfilTitulo,
      t.menuComoFunciona,
    ];
    final y = [for (final e in textos0) tester.getCenter(find.text(e)).dy];
    expect(y, orderedEquals([...y]..sort()));
    expect(find.text(t.menuGuardarNori), findsNothing);
  });

  testWidgets('como el de Focus: tres grupos, y Ajustes con Perfil y Cómo '
      'funciona', (tester) async {
    pantalla(tester, tamano: const Size(400, 900));
    late List<List<EntradaMenuNorday>> grupos;
    await tester.pumpWidget(
      Montaje().app(
        Builder(
          builder: (context) {
            grupos = gruposMenuConocimiento(
              context,
              usuarioId: 42,
              invitado: true,
            );
            return const SizedBox();
          },
        ),
      ),
    );

    expect(
      [
        for (final g in grupos) [for (final e in g) e.icono],
      ],
      [
        [LucideIcons.cloudUpload],
        [LucideIcons.palette, LucideIcons.store, LucideIcons.medal],
        [
          LucideIcons.settings,
          LucideIcons.userRound,
          LucideIcons.circleQuestionMark,
        ],
      ],
    );
  });

  testWidgets('un invitado ve «Guarda a Nori» la primera', (tester) async {
    pantalla(tester, tamano: const Size(400, 900));
    await _abrir(tester, invitado: true);
    final t = await textos();
    final core = await NordayCoreLocalizations.delegate.load(
      const Locale('es'),
    );

    expect(find.text(t.menuGuardarNori), findsOneWidget);
    expect(
      tester.getCenter(find.text(t.menuGuardarNori)).dy,
      lessThan(tester.getCenter(find.text(core.aparienciaTitulo)).dy),
    );
  });

  testWidgets('tras guardar la cuenta, «Guarda a Nori» deja de salir sin '
      'reiniciar', (tester) async {
    pantalla(tester, tamano: const Size(400, 900));
    await _abrir(tester, invitado: true);
    final t = await textos();
    expect(find.text(t.menuGuardarNori), findsOneWidget);

    await tester.tapAt(const Offset(5, 5));
    await asentar(tester);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('proveedorAuth', 'GOOGLE');
    await _reabrir(tester);

    expect(find.text(t.menuGuardarNori), findsNothing);
  });

  testWidgets('cada entrada abre su pantalla con el usuarioId bueno', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 900));
    await _abrir(tester);
    final t = await textos();
    final core = await NordayCoreLocalizations.delegate.load(
      const Locale('es'),
    );

    await _tocar(tester, core.tiendaTitulo);
    final tienda = tester.widget<TiendaScreen>(find.byType(TiendaScreen));
    expect(tienda.usuarioId, 42);
    expect(tienda.escaparate, isTrue);
    expect(tienda.alIrANori, isNotNull);
    await _volver(tester);

    await _reabrir(tester);
    await _tocar(tester, core.aparienciaTitulo);
    final apariencia = tester.widget<AparienciaScreen>(
      find.byType(AparienciaScreen),
    );
    expect(apariencia.usuarioId, 42);
    expect(apariencia.alIrANori, isNotNull);
    await _volver(tester);

    await _reabrir(tester);
    await _tocar(tester, core.logrosTitulo);
    expect(
      tester.widget<LogrosScreen>(find.byType(LogrosScreen)).usuarioId,
      42,
    );
    await _volver(tester);

    await _reabrir(tester);
    await _tocar(tester, t.ajustesTitulo);
    expect(find.byType(AjustesScreen), findsOneWidget);
    await _volver(tester);

    await _reabrir(tester);
    await _tocar(tester, t.menuComoFunciona);
    expect(find.byType(ComoFuncionaScreen), findsOneWidget);
    await _volver(tester);
  });

  testWidgets('Perfil no lleva los avisos de Habits y sí cerrar sesión', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 900));
    await _abrir(tester);
    final core = await NordayCoreLocalizations.delegate.load(
      const Locale('es'),
    );

    await _tocar(tester, core.perfilTitulo);

    final cuenta = tester.widget<PerfilScreen>(find.byType(PerfilScreen));
    expect(cuenta.usuarioId, 42);
    expect(cuenta.mostrarAvisosApp, isFalse);
    expect(cuenta.alCerrarSesion, isNotNull);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('sin desbordes en $identidad, letra ×$letra, a 320', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: letra);
        await _abrir(tester, invitado: true);

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('panel_menu_norday')), findsOneWidget);
      });
    }
  }
}
