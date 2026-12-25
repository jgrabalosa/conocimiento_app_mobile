import 'dart:async';

import 'package:conocimiento_app_mobile/models/temas.dart';
import 'package:conocimiento_app_mobile/screens/entrada_screen.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/widgets/portal_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('quien llega nuevo elige sus temas y, al empezar, el shell', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 1400));
    m.api.temasDados = temasPrueba(nuevo: true);
    await abrir(tester);
    expect(find.byType(EntradaScreen), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);

    await tester.tap(find.byKey(const ValueKey('subtema_2')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('temas_seguir')));
    await asentar(tester);
    expect(m.api.temasGuardados, [
      {2},
    ]);
    expect(find.byType(HomeShell), findsOneWidget);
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

  testWidgets(
    'sin red, el segundo día pasa quien eligió sus temas el primero',
    (tester) async {
      pantalla(tester, tamano: const Size(400, 1400));
      m.api.temasDados = temasPrueba(nuevo: true);
      await abrir(tester);
      await tester.tap(find.byKey(const ValueKey('temas_seguir')));
      await asentar(tester);
      expect(find.byType(HomeShell), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      m.api.errores['temas'] = sinRed;
      await abrir(tester);
      expect(find.byType(HomeShell), findsOneWidget);
    },
  );

  testWidgets('un fallo del servidor no deja pasar a quien no ha entrado '
      'nunca', (tester) async {
    m.api.errores['temas'] = errorApi(MotivoError.otro);
    await abrir(tester);
    expect(find.byType(HomeShell), findsNothing);
  });

  testWidgets('quien ya había entrado pasa sin esperar al servidor; lo de los '
      'retos, lo último que dijo (P11, D-157)', (tester) async {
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
