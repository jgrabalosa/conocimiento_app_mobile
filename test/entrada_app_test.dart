import 'dart:io';

import 'package:conocimiento_app_mobile/l10n/textos_conocimiento.dart';
import 'package:conocimiento_app_mobile/main.dart';
import 'package:conocimiento_app_mobile/services/arranque.dart';
import 'package:conocimiento_app_mobile/services/crashlytics_service.dart';
import 'package:conocimiento_app_mobile/widgets/nori_bienvenida.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

/// La entrada, como la de Norday Habits y Norday Focus, y Firebase.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('el arranque lleva el Nori de la app y la marca abajo', (
    tester,
  ) async {
    VersionMinimaService.leerVersionInstalada = () async => 10;
    VersionMinimaService.pedirVersionMinima = (_) async => 11;
    addTearDown(VersionMinimaService.reiniciarParaTest);
    await tester.pumpWidget(Montaje().app(const SplashScreen()));
    final splash = tester.widget<SplashGenerico<Sesion>>(
      find.byType(SplashGenerico<Sesion>),
    );
    expect(splash.rutaImagen, 'assets/branding/arranque_centro.png');
    expect(splash.anchoImagen, 288);
    expect(splash.rutaMarca, 'assets/branding/arranque_marca.png');
    expect(splash.wordmark, isNull);
    expect(splash.colorFondo, const Color(0xFF0A1628));
    // Las imágenes existen: si no, `Image` deja un error al pintar.
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.byType(Image), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('la bienvenida lleva el Nori del icono', (tester) async {
    registrarTextosConocimiento();
    pantalla(tester);
    await tester.pumpWidget(Montaje().app(bienvenida()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(NoriBienvenidaConocimiento), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('el arranque nativo usa las mismas imágenes y el mismo fondo', () {
    String leer(String f) =>
        File('android/app/src/main/res/$f').readAsStringSync();
    for (final noche in ['', '-night']) {
      final doce = leer('values$noche-v31/styles.xml');
      expect(doce, contains('#0A1628'));
      expect(doce, contains('@drawable/android12splash'));
      expect(doce, contains('@drawable/android12branding'));
      expect(doce, isNot(contains('IconBackground')));
      expect(leer('drawable$noche/launch_background.xml'), contains('splash'));
    }
  });

  test('sin Firebase la app arranca igual y nadie lanza', () async {
    await expectLater(arrancarFirebase(), completes);
    await expectLater(CrashlyticsService.identificarUsuario(7), completes);
    await expectLater(registrarMovil(7), completes);
  });
}
