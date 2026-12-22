import 'package:conocimiento_app_mobile/screens/como_funciona_screen.dart';
import 'package:conocimiento_app_mobile/screens/perfil_conocimiento_screen.dart';
import 'package:conocimiento_app_mobile/screens/ramas_screen.dart';
import 'package:conocimiento_app_mobile/widgets/ajuste_aviso.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

const _filas = [
  'perfil_nori',
  'perfil_tienda',
  'perfil_apariencia',
  'perfil_logros',
  'perfil_ramas',
  'aviso_activo',
  'perfil_cuenta',
  'perfil_como_funciona',
];

Future<Montaje> _abrir(
  WidgetTester tester, {
  bool invitado = false,
  int usuarioId = 42,
  bool activa = true,
}) async {
  SharedPreferences.setMockInitialValues({
    if (invitado) 'proveedorAuth': ApiServiceCore.proveedorInvitado,
  });
  final m = Montaje();
  await tester.pumpWidget(
    m.pestana(PerfilConocimientoScreen(activa: activa, usuarioId: usuarioId)),
  );
  await asentar(tester);
  return m;
}

Future<void> _tocar(WidgetTester tester, String clave) async {
  await tester.tap(find.byKey(ValueKey(clave)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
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

  testWidgets('están todas las filas', (tester) async {
    pantalla(tester, tamano: const Size(400, 1800));
    await _abrir(tester);
    final t = await textos();

    for (final clave in _filas) {
      expect(find.byKey(ValueKey(clave)), findsOneWidget, reason: clave);
    }
    expect(find.text(t.perfilGrupoNori), findsOneWidget);
    expect(find.text(t.perfilGrupoLectura), findsOneWidget);
    expect(find.text(t.perfilGrupoCuenta), findsOneWidget);
    expect(find.byType(AjusteAviso), findsOneWidget);
    expect(find.byKey(const ValueKey('perfil_guardar_nori')), findsNothing);
  });

  testWidgets('un invitado ve «Guarda a Nori»; al guardar la cuenta, no', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 1800));
    final m = await _abrir(tester, invitado: true);

    expect(find.byKey(const ValueKey('perfil_guardar_nori')), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('proveedorAuth', 'GOOGLE');
    m.servicios.avisarCuentaGuardada();
    await asentar(tester);

    expect(find.byKey(const ValueKey('perfil_guardar_nori')), findsNothing);
  });

  testWidgets('quien tiene cuenta no ve «Guarda a Nori»', (tester) async {
    pantalla(tester, tamano: const Size(400, 1800));
    await _abrir(tester);
    final t = await textos();

    expect(find.text(t.perfilGuardarNori), findsNothing);
  });

  testWidgets('cada fila abre su pantalla con el usuarioId bueno', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 1800));
    await _abrir(tester);

    Future<void> volver() async {
      nordayNavigatorKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
    }

    await _tocar(tester, 'perfil_tienda');
    final tienda = tester.widget<TiendaScreen>(find.byType(TiendaScreen));
    expect(tienda.usuarioId, 42);
    expect(tienda.escaparate, isTrue);
    expect(tienda.alIrANori, isNotNull);
    await volver();

    await _tocar(tester, 'perfil_apariencia');
    final apariencia = tester.widget<AparienciaScreen>(
      find.byType(AparienciaScreen),
    );
    expect(apariencia.usuarioId, 42);
    expect(apariencia.alIrANori, isNotNull);
    await volver();

    await _tocar(tester, 'perfil_logros');
    expect(
      tester.widget<LogrosScreen>(find.byType(LogrosScreen)).usuarioId,
      42,
    );
    await volver();

    await _tocar(tester, 'perfil_nori');
    final nori = tester.widget<MascotaScreen>(find.byType(MascotaScreen));
    expect(nori.usuarioId, 42);
    expect(nori.disenoZona, isTrue);
    expect(nori.ayudaAnimo, isNotNull);
    expect(nori.ayudaXp, isNotNull);
    await volver();

    await _tocar(tester, 'perfil_ramas');
    expect(tester.widget<RamasScreen>(find.byType(RamasScreen)).editar, isTrue);
    await volver();

    await _tocar(tester, 'perfil_como_funciona');
    expect(find.byType(ComoFuncionaScreen), findsOneWidget);
    await volver();
  });

  testWidgets('Mi cuenta lleva los avisos de la app y cerrar sesión', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 1800));
    await _abrir(tester);

    await _tocar(tester, 'perfil_cuenta');

    final cuenta = tester.widget<PerfilScreen>(find.byType(PerfilScreen));
    expect(cuenta.usuarioId, 42);
    expect(cuenta.mostrarAvisosApp, isTrue);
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
        await tester.drag(find.byType(ListView), const Offset(0, -2000));
        await asentar(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
