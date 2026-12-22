import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/models/pestana.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/screens/biblioteca_screen.dart';
import 'package:conocimiento_app_mobile/screens/explorar_screen.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/hoy_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

Finder _enBarra(String texto) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(texto));

Future<Montaje> _abrir(WidgetTester tester) async {
  final m = Montaje();
  await tester.pumpWidget(m.app(const HomeShell()));
  await asentar(tester);
  return m;
}

Future<void> _tocar(WidgetTester tester, String etiqueta) async {
  await tester.tap(_enBarra(etiqueta));
  await asentar(tester);
}

bool _activa(WidgetTester tester, Type tipo) {
  final w = tester.widget(find.byType(tipo, skipOffstage: false));
  return switch (w) {
    HoyScreen() => w.activa,
    MascotaScreen() => w.activa,
    ExplorarScreen() => w.activa,
    BibliotecaScreen() => w.activa,
    _ => throw StateError('no es una pestaña'),
  };
}

final _panel = find.byKey(const Key('panel_menu_norday'));

int _elegida(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  // El cuarto de Nori, del core, pide a la red: un cliente que da 404, puesto
  // antes de que nadie use `ApiServiceCore.cliente`.
  http.runWithClient(
    () => ApiServiceCore.cliente,
    () => MockClient((_) async => http.Response('{}', 404)),
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    nombreMascotaNotifier.value = null;
  });
  tearDown(() => nombreMascotaNotifier.value = null);

  testWidgets('abre en Hoy con las cinco etiquetas y solo Hoy montada', (
    tester,
  ) async {
    await _abrir(tester);
    final t = await textos();

    final etiquetas = [
      t.navHoy,
      t.navNori,
      t.navExplorar,
      t.navBiblioteca,
      t.navMenu,
    ];
    final x = [for (final e in etiquetas) tester.getCenter(_enBarra(e)).dx];
    expect(x, orderedEquals([...x]..sort()));
    expect(find.byType(HoyScreen), findsOneWidget);
    expect(find.byType(MascotaScreen, skipOffstage: false), findsNothing);
    expect(find.byType(ExplorarScreen, skipOffstage: false), findsNothing);
    expect(find.byType(BibliotecaScreen, skipOffstage: false), findsNothing);

    await _tocar(tester, t.navExplorar);
    await _tocar(tester, t.navHoy);
    expect(find.byType(ExplorarScreen, skipOffstage: false), findsOneWidget);
    expect(find.byType(HoyScreen), findsOneWidget);
  });

  testWidgets('la pestaña de Nori lleva su nombre y se repinta al cambiarlo', (
    tester,
  ) async {
    await _abrir(tester);
    final t = await textos();
    expect(_enBarra(t.navNori), findsOneWidget);

    nombreMascotaNotifier.value = 'Tuco';
    await tester.pump();
    expect(_enBarra('Tuco'), findsOneWidget);
    expect(_enBarra(t.navNori), findsNothing);

    nombreMascotaNotifier.value = '   ';
    await tester.pump();
    expect(_enBarra(t.navNori), findsOneWidget);
  });

  testWidgets('la pestaña de Nori monta el cuarto embebido con sus ayudas', (
    tester,
  ) async {
    await _abrir(tester);
    final t = await textos();
    await _tocar(tester, t.navNori);

    final nori = tester.widget<MascotaScreen>(find.byType(MascotaScreen));
    expect(nori.usuarioId, 7);
    expect(nori.embebida, isTrue);
    expect(nori.disenoZona, isTrue);
    expect(nori.alCambiarHojaAbierta, isNotNull);
    expect(nori.ayudaAnimo, isNotNull);
    expect(nori.ayudaXp, isNotNull);
    expect(_activa(tester, MascotaScreen), isTrue);
  });

  group('el Menú', () {
    testWidgets('abre el panel y deja elegida la pestaña de antes', (
      tester,
    ) async {
      await _abrir(tester);
      final t = await textos();
      await _tocar(tester, t.navExplorar);
      expect(_elegida(tester), PestanaConocimiento.explorar.index);

      await _tocar(tester, t.navMenu);

      expect(_panel, findsOneWidget);
      expect(_elegida(tester), PestanaConocimiento.explorar.index);
      expect(_activa(tester, ExplorarScreen), isTrue);
    });

    testWidgets('dos toques seguidos abren un solo panel', (tester) async {
      await _abrir(tester);
      final t = await textos();

      await tester.tap(_enBarra(t.navMenu));
      await tester.tap(_enBarra(t.navMenu));
      await asentar(tester);

      expect(_panel, findsOneWidget);
    });

    testWidgets('al abrirlo relee si es invitado', (tester) async {
      await _abrir(tester);
      final t = await textos();
      await _tocar(tester, t.navMenu);
      expect(find.text(t.menuGuardarNori), findsNothing);

      // Cerrar el panel y volverse invitado «en otra pantalla».
      await tester.tapAt(const Offset(5, 5));
      await asentar(tester);
      expect(_panel, findsNothing);
      SharedPreferences.setMockInitialValues({
        'proveedorAuth': ApiServiceCore.proveedorInvitado,
      });
      await _tocar(tester, t.navMenu);
      expect(find.text(t.menuGuardarNori), findsOneWidget);
    });
  });

  group('la hoja de Nori', () {
    Future<void> abrirHoja(WidgetTester tester) async {
      final t = await textos();
      await _tocar(tester, t.navNori);
      tester
          .widget<MascotaScreen>(find.byType(MascotaScreen))
          .alCambiarHojaAbierta!(true);
      await asentar(tester);
    }

    testWidgets('esconde la barra y al cambiar de pestaña vuelve', (
      tester,
    ) async {
      final m = await _abrir(tester);
      expect(find.byType(NavigationBar), findsOneWidget);
      await abrirHoja(tester);
      expect(find.byType(NavigationBar), findsNothing);

      m.servicios.pedirPestana(PestanaConocimiento.explorar);
      await asentar(tester);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('Atrás con la hoja abierta no lleva a Hoy', (tester) async {
      await _abrir(tester);
      await abrirHoja(tester);

      await tester.binding.handlePopRoute();
      await asentar(tester);

      expect(_activa(tester, MascotaScreen), isTrue);
    });
  });

  testWidgets('activa es true solo en la pestaña que se ve', (tester) async {
    await _abrir(tester);
    final t = await textos();
    expect(_activa(tester, HoyScreen), isTrue);

    await _tocar(tester, t.navExplorar);
    expect(_activa(tester, HoyScreen), isFalse);
    expect(_activa(tester, ExplorarScreen), isTrue);
  });

  testWidgets('pedirPestana cierra lo de encima y va a la pestaña', (
    tester,
  ) async {
    final m = await _abrir(tester);
    Navigator.of(tester.element(find.byType(HomeShell))).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('encima')),
      ),
    );
    await asentar(tester);
    expect(find.text('encima'), findsOneWidget);

    m.servicios.pedirPestana(PestanaConocimiento.explorar);
    await asentar(tester);

    expect(find.text('encima'), findsNothing);
    expect(find.byType(ExplorarScreen), findsOneWidget);
    expect(m.servicios.pestanaPedida.value, isNull);
  });

  testWidgets('pedirPestana(nori) cierra lo de encima y va con Nori', (
    tester,
  ) async {
    final m = await _abrir(tester);
    Navigator.of(tester.element(find.byType(HomeShell))).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('encima')),
      ),
    );
    await asentar(tester);

    m.servicios.pedirPestana(PestanaConocimiento.nori);
    await asentar(tester);

    expect(find.text('encima'), findsNothing);
    expect(find.byType(MascotaScreen), findsOneWidget);
    expect(_activa(tester, MascotaScreen), isTrue);
  });

  group('atrás', () {
    late List<String> llamadasPlataforma;

    setUp(() => llamadasPlataforma = []);

    void espiarPlataforma(WidgetTester tester) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (llamada) async {
          llamadasPlataforma.add(llamada.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
    }

    testWidgets('desde otra pestaña va a Hoy sin salir', (tester) async {
      espiarPlataforma(tester);
      await _abrir(tester);
      final t = await textos();
      await _tocar(tester, t.navExplorar);

      await tester.binding.handlePopRoute();
      await asentar(tester);

      expect(_activa(tester, HoyScreen), isTrue);
      expect(llamadasPlataforma, isNot(contains('SystemNavigator.pop')));
    });

    testWidgets('en Hoy, la segunda seguida sale', (tester) async {
      espiarPlataforma(tester);
      await _abrir(tester);
      final t = await textos();

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text(t.shellPulsaAtras), findsOneWidget);
      expect(llamadasPlataforma, isNot(contains('SystemNavigator.pop')));

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(llamadasPlataforma, contains('SystemNavigator.pop'));
    });

    testWidgets('con 3 segundos entre las dos, no sale', (tester) async {
      espiarPlataforma(tester);
      final m = await _abrir(tester);

      await tester.binding.handlePopRoute();
      await tester.pump();
      m.ahora = m.ahora.add(const Duration(seconds: 3));
      await tester.binding.handlePopRoute();
      await tester.pump();

      expect(llamadasPlataforma, isNot(contains('SystemNavigator.pop')));
    });
  });

  testWidgets('avisarCuentaGuardada monta a Nori con el usuario nuevo', (
    tester,
  ) async {
    final m = await _abrir(tester);
    final t = await textos();
    await _tocar(tester, t.navNori);
    expect(
      tester.widget<MascotaScreen>(find.byType(MascotaScreen)).usuarioId,
      7,
    );
    expect(m.mascotasPedidas, [7]);

    m.usuario = 9;
    m.servicios.avisarCuentaGuardada();
    await asentar(tester);

    expect(
      tester.widget<MascotaScreen>(find.byType(MascotaScreen)).usuarioId,
      9,
    );
    expect(m.mascotasPedidas, [7, 9]);
  });

  group('la cola de lecturas', () {
    PeticionLectura lectura(String clave, DateTime leida) =>
        PeticionLectura(clave: clave, pildoraId: 3, leidaUtc: leida);

    testWidgets('al abrir el shell se envía lo guardado y Hoy recarga', (
      tester,
    ) async {
      final m = Montaje();
      await m.cola.encolar(lectura('a', m.ahora), usuarioId: 7);
      await tester.pumpWidget(m.app(const HomeShell()));
      await asentar(tester);
      expect(m.api.lecturas.map((l) => l.clave), ['a']);
      expect(m.cola.pendientes.value, isEmpty);
      expect(m.servicios.cambios.value, 1);
    });

    testWidgets('al volver a primer plano se vuelve a intentar', (
      tester,
    ) async {
      final m = Montaje();
      m.api.envios.add(const LecturaFallida(sinRed));
      await m.cola.encolar(lectura('a', m.ahora), usuarioId: 7);
      await tester.pumpWidget(m.app(const HomeShell()));
      await asentar(tester);
      expect(m.cola.pendientes.value, hasLength(1));
      expect(m.api.lecturas, hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await asentar(tester);
      expect(m.api.lecturas, hasLength(2));
      expect(m.cola.pendientes.value, isEmpty);
      expect(m.servicios.cambios.value, 1);
    });

    testWidgets('al guardar la cuenta con otro id, las del invitado pasan a '
        'ella', (tester) async {
      final m = Montaje(usuarioId: 5);
      // Sin red: se quedan en la cola y se ve de quién son.
      m.api.envios.addAll([
        const LecturaFallida(sinRed),
        const LecturaFallida(sinRed),
      ]);
      await m.cola.encolar(lectura('a', m.ahora), usuarioId: 5);
      await tester.pumpWidget(m.app(const HomeShell()));
      await asentar(tester);
      expect(m.cola.pendientes.value.single.usuarioId, 5);

      m.usuario = 9;
      m.servicios.avisarCuentaGuardada();
      await asentar(tester);
      expect(m.cola.pendientes.value.map((e) => (e.clave, e.usuarioId)), [
        ('a', 9),
      ]);
    });
  });

  testWidgets('«Ver mis logros» de la celebración abre Logros y se suelta', (
    tester,
  ) async {
    await _abrir(tester);
    expect(CelebracionService.alVerLogros, isNotNull);

    CelebracionService.alVerLogros!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final pantalla = tester.widget<LogrosScreen>(find.byType(LogrosScreen));
    expect(pantalla.usuarioId, 7);

    await tester.pumpWidget(const SizedBox());
    expect(CelebracionService.alVerLogros, isNull);
  });

  for (final identidad in identidadesPrueba) {
    for (final ancho in [320.0, 411.0]) {
      for (final letra in [1.0, 2.0]) {
        testWidgets(
          'barra en $identidad a ${ancho.toInt()} con letra ×$letra',
          (tester) async {
            pantalla(
              tester,
              identidad: identidad,
              letra: letra,
              tamano: Size(ancho, 640),
            );
            await _abrir(tester);
            final t = await textos();

            expect(tester.takeException(), isNull);
            for (final e in [
              t.navHoy,
              t.navNori,
              t.navExplorar,
              t.navBiblioteca,
              t.navMenu,
            ]) {
              final r = tester.getRect(_enBarra(e));
              expect(r.height, lessThan(30), reason: e);
              expect(r.left, greaterThanOrEqualTo(0), reason: e);
              expect(r.right, lessThanOrEqualTo(ancho), reason: e);
            }
          },
        );
      }
    }
  }
}
