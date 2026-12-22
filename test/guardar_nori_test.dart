import 'package:conocimiento_app_mobile/l10n/textos_conocimiento.dart';
import 'package:conocimiento_app_mobile/screens/menu_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/entrada.dart';
import 'package:conocimiento_app_mobile/services/guardar_nori.dart';
import 'package:conocimiento_app_mobile/widgets/hoja_avisos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

void main() {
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

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'proveedorAuth': ApiServiceCore.proveedorInvitado,
    });
    // Sin esto la hoja del core habla de hábitos.
    registrarTextosConocimiento();
  });

  Future<Montaje> abrirHoja(WidgetTester tester, String origen) async {
    final m = Montaje()..guardarReal = true;
    await tester.pumpWidget(
      m.app(
        Builder(
          builder: (context) => TextButton(
            key: const ValueKey('abrir'),
            onPressed: () => m.servicios.guardarNori(context, origen: origen),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('abrir')));
    await asentar(tester);
    return m;
  }

  Future<void> cerrarHoja(WidgetTester tester) async {
    final core = await NordayCoreLocalizations.delegate.load(
      const Locale('es'),
    );
    await tester.tap(find.text(core.guardaMasTarde));
    await asentar(tester);
  }

  group('el texto de la hoja «Guarda a Nori»', () {
    for (final (origen, texto) in [
      ('racha_3', (t) => t.guardarRacha3),
      ('racha_7', (t) => t.guardarRacha7),
      ('perfil', (t) => t.invitadoGuardarTexto),
    ]) {
      testWidgets('con origen $origen', (tester) async {
        pantalla(tester, tamano: const Size(390, 844));
        await abrirHoja(tester, origen);
        final t = await textos();
        expect(find.text(texto(t)), findsOneWidget);
        await cerrarHoja(tester);
        expect(origenGuardarAbierto, isNull);
      });
    }

    testWidgets('vuelve al de siempre después, también desde el Menú', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 900));
      await abrirHoja(tester, 'racha_3');
      final t = await textos();
      expect(find.text(t.guardarRacha3), findsOneWidget);
      await cerrarHoja(tester);
      expect(find.text(t.guardarRacha3), findsNothing);

      // Ahora, desde el Menú (origen perfil).
      final m = Montaje()..guardarReal = true;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        m.app(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                key: const ValueKey('abrir_menu'),
                onPressed: () => abrirMenuConocimiento(
                  context,
                  usuarioId: 42,
                  alturaBarra: 80,
                ),
                child: const Text('menu'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('abrir_menu')));
      await asentar(tester);
      await tester.tap(find.text(t.menuGuardarNori));
      await asentar(tester);
      expect(find.text(t.invitadoGuardarTexto), findsOneWidget);
      expect(find.text(t.guardarRacha3), findsNothing);
      expect(m.guardarOfrecidos, ['perfil']);
    });
  });

  group('la hoja de los avisos, la segunda vez', () {
    Future<Montaje> abrirAvisos(WidgetTester tester) async {
      final m = Montaje();
      await tester.pumpWidget(
        m.app(
          Builder(
            builder: (context) => TextButton(
              key: const ValueKey('abrir'),
              onPressed: () => mostrarHojaAvisos(context, usuarioId: 7),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('abrir')));
      await asentar(tester);
      return m;
    }

    testWidgets('«Sí, avísame» pide el permiso y cierra', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await abrirAvisos(tester);
      expect(find.byKey(const ValueKey('avisos_si')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('avisos_si')));
      await asentar(tester);
      expect(m.avisosPedidos, [7]);
      expect(m.ajustesAbiertos, 0);
      expect(find.byKey(const ValueKey('avisos_si')), findsNothing);
    });

    testWidgets('si el sistema ya no pregunta, «Sí» abre los ajustes', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = Montaje()..ajustesBloqueados = true;
      await tester.pumpWidget(
        m.app(
          Builder(
            builder: (context) => TextButton(
              key: const ValueKey('abrir'),
              onPressed: () => mostrarHojaAvisos(context, usuarioId: 7),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('abrir')));
      await asentar(tester);
      await tester.tap(find.byKey(const ValueKey('avisos_si')));
      await asentar(tester);
      expect(m.ajustesAbiertos, 1);
      expect(m.avisosPedidos, isEmpty);
      expect(find.byKey(const ValueKey('avisos_si')), findsNothing);
    });

    testWidgets('«Ahora no» cierra sin pedir nada', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await abrirAvisos(tester);
      await tester.tap(find.byKey(const ValueKey('avisos_no')));
      await asentar(tester);
      expect(m.avisosPedidos, isEmpty);
      expect(m.ajustesAbiertos, 0);
      expect(find.byKey(const ValueKey('avisos_no')), findsNothing);
    });

    for (final identidad in identidadesPrueba) {
      for (final letra in [1.0, 2.0]) {
        testWidgets('sin desbordes en $identidad, letra ×$letra, a 320', (
          tester,
        ) async {
          pantalla(tester, identidad: identidad, letra: letra);
          await abrirAvisos(tester);
          expect(find.byKey(const ValueKey('avisos_si')), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('lo ofrecido, a mano', () {
    test('apuntarAvisosOtraVez es por usuario', () async {
      await apuntarAvisosOtraVez(7);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('${claveAvisosOtraVez}7'), isTrue);
      expect(prefs.getBool('${claveAvisosOtraVez}8'), isNull);
    });

    test('el origen de racha lleva su nombre', () {
      expect(origenRacha3, 'racha_3');
      expect(origenRacha7, 'racha_7');
    });
  });
}
