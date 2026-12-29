import 'dart:async';

import 'package:conocimiento_app_mobile/models/temas.dart';
import 'package:conocimiento_app_mobile/screens/entrada_screen.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/widgets/carta_match.dart';
import 'package:conocimiento_app_mobile/widgets/gancho_entrada.dart';
import 'package:conocimiento_app_mobile/widgets/portal_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

void main() {
  late Montaje m;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    m = Montaje();
  });

  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(m.app(const PortalConocimiento()));
    await asentar(tester);
  }

  testWidgets('quien ya eligió entra al shell, con una sola llamada', (
    tester,
  ) async {
    m.api.temasDados = temasPrueba(retosActivos: true);
    await abrir(tester);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(m.api.llamadas.where((l) => l == 'temas'), hasLength(1));
    expect(m.servicios.retosActivos, isTrue);
  });

  /// Llega nuevo, con una píldora de cada tema.
  Future<void> llegarNuevo(WidgetTester tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    m.api
      ..temasDados = temasPrueba(nuevo: true)
      ..tarjetasDadas = [
        for (var i = 1; i <= 6; i++)
          tarjetaPrueba(i, subtema: CuentaSubtema(id: i)),
      ]
      ..pildorasDadas = {for (var i = 1; i <= 6; i++) i: pildoraPrueba(id: i)};
    await abrir(tester);
    expect(find.byType(EntradaScreen), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);
  }

  final primera = find.byType(GanchoEntrada).first;
  Future<void> atras(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await asentar(tester);
  }

  testWidgets('quien llega nuevo elige una y se abre por su portada; al '
      'cerrarla está el shell, no otra vez la entrada', (tester) async {
    await llegarNuevo(tester);
    final id = tester.widget<GanchoEntrada>(primera).tarjeta.id;
    await tester.tap(primera);
    await asentar(tester);
    final pildora = tester.widget<PildoraScreen>(find.byType(PildoraScreen));
    expect(pildora.pildoraId, id);
    // Los temas se guardan como están, todos encendidos, y ella se queda por
    // leer, como con el corazón de Match.
    expect(m.api.temasGuardados, [<int>{}]);
    expect(m.api.llamadas, contains('ponerEnCola $id'));
    // El shell ya espera debajo.
    expect(find.byType(EntradaScreen, skipOffstage: false), findsNothing);
    expect(find.byType(HomeShell, skipOffstage: false), findsOneWidget);

    await atras(tester);
    expect(find.byType(PildoraScreen), findsNothing);
    expect(find.byType(HomeShell), findsOneWidget);
    // Y Match no la vuelve a sacar.
    final carta = tester.widget<CartaMatch>(find.byType(CartaMatch));
    expect(carta.tarjeta.id, isNot(id));
    expect(carta.siguiente?.id, isNot(id));
  });

  testWidgets('mientras entra la píldora no asoma el shell; y si se vuelve '
      'antes de que acabe de entrar, tampoco se ve la entrada', (tester) async {
    await llegarNuevo(tester);
    final cola = m.api.esperas['ponerEnCola'] = Completer<void>();
    await tester.tap(primera);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(HomeShell, skipOffstage: false), findsNothing);
    nordayNavigatorKey.currentState!.pop();
    await asentar(tester);
    expect(find.byType(EntradaScreen, skipOffstage: false), findsNothing);
    expect(find.byType(HomeShell), findsOneWidget);
    cola.complete();
    await asentar(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('con el servidor lento, el shell no espera más de la cuenta', (
    tester,
  ) async {
    await llegarNuevo(tester);
    final cola = m.api.esperas['ponerEnCola'] = Completer<void>();
    await tester.tap(primera);
    await asentar(tester);
    expect(find.byType(HomeShell, skipOffstage: false), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await asentar(tester);
    expect(find.byType(HomeShell, skipOffstage: false), findsOneWidget);
    cola.complete();
    await asentar(tester);
  });

  testWidgets('aunque no se pueda guardar nada, no vuelve a salir', (
    tester,
  ) async {
    await llegarNuevo(tester);
    m.api.errores['guardarTemas'] = sinRed;
    m.api.errores['ponerEnCola'] = sinRed;
    await tester.tap(find.byKey(const ValueKey('entrada_elige_nori')));
    await asentar(tester);
    expect(find.byType(PildoraScreen), findsOneWidget);
    await atras(tester);
    expect(find.byType(HomeShell), findsOneWidget);

    // Se cierra la app a medias y se abre otro día: el servidor aún lo da por
    // nuevo.
    await tester.pumpWidget(const SizedBox());
    await abrir(tester);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(EntradaScreen), findsNothing);
  });

  testWidgets('con temas y sin ninguna píldora que enseñar, al shell; cuando '
      'las haya, la entrada', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    m.api.temasDados = temasPrueba(nuevo: true);
    await abrir(tester);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(m.api.temasGuardados, isEmpty);

    await tester.pumpWidget(const SizedBox());
    m.api.tarjetasDadas = [
      tarjetaPrueba(1, subtema: const CuentaSubtema(id: 1)),
    ];
    await abrir(tester);
    expect(find.byType(EntradaScreen), findsOneWidget);
  });

  testWidgets('sin temas publicados entra igual', (tester) async {
    m.api.temasDados = const TemasUsuario(nuevo: true);
    await abrir(tester);
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('sin red y sin haber entrado nunca, el error; Reintentar lo '
      'arregla', (tester) async {
    m.api.errores['temas'] = sinRed;
    await abrir(tester);
    expect(find.byType(HomeShell), findsNothing);
    m.api.errores.clear();
    await tester.tap(find.text((await textos()).errorReintentar));
    await asentar(tester);
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('sin red, quien ya había entrado pasa; otro usuario, no', (
    tester,
  ) async {
    await abrir(tester);
    await tester.pumpWidget(const SizedBox());
    m.api.errores['temas'] = sinRed;
    await abrir(tester);
    expect(find.byType(HomeShell), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    m.usuario = 8;
    await abrir(tester);
    expect(find.byType(HomeShell), findsNothing);
  });

  testWidgets('sin red, el segundo día pasa quien eligió la primera', (
    tester,
  ) async {
    await llegarNuevo(tester);
    await tester.tap(primera);
    await asentar(tester);
    await tester.pumpWidget(const SizedBox());

    m.api.errores['temas'] = sinRed;
    await abrir(tester);
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('un fallo del servidor no deja pasar a quien no ha entrado '
      'nunca', (tester) async {
    m.api.errores['temas'] = errorApi(MotivoError.otro);
    await abrir(tester);
    expect(find.byType(HomeShell), findsNothing);
  });

  testWidgets('quien ya había entrado pasa sin esperar al servidor; lo de los '
      'retos, lo último que dijo', (tester) async {
    m.api.temasDados = temasPrueba(retosActivos: true);
    await abrir(tester);
    await tester.pumpWidget(const SizedBox());

    m.servicios.retosActivos = false;
    final espera = m.api.esperas['temas'] = Completer<void>();
    await abrir(tester);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(m.servicios.retosActivos, isTrue);

    m.api.temasDados = temasPrueba();
    espera.complete();
    await asentar(tester);
    expect(m.servicios.retosActivos, isFalse);
  });
}
