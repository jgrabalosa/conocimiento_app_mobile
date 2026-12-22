import 'package:conocimiento_app_mobile/main.dart';
import 'package:conocimiento_app_mobile/models/preferencia_categoria.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

/// La APK de prueba del 22-dic-2026: Android ponía un velo casi negro detrás de
/// los tres botones y la barra de abajo se veía cortada.
void main() {
  for (final (identidad, botones) in const [
    ('TEMA_PROFUNDIDAD', Brightness.light),
    ('TEMA_NEOTOKYO_PLUS', Brightness.light),
    ('TEMA_DULCE', Brightness.dark),
  ]) {
    testWidgets('$identidad: sin velo tras los botones, en el shell y en una '
        'píldora', (tester) async {
      pantalla(tester, identidad: identidad, tamano: const Size(390, 844));
      tester.view.padding = const FakeViewPadding(top: 36, bottom: 48);
      tester.view.viewPadding = const FakeViewPadding(top: 36, bottom: 48);
      final m = Montaje();
      m.api.preferenciasDadas = [
        PreferenciaCategoria(categoriaId: 1, nombre: 'r', estado: 'QUIERE'),
      ];
      m.api.pildorasDadas = {3: pildoraPrueba()};
      await tester.pumpWidget(
        ConocimientoApp(servicios: m.servicios, home: const HomeShell()),
      );
      await asentar(tester);
      void comprobar() {
        final estilo = SystemChrome.latestStyle!;
        expect(estilo.systemNavigationBarContrastEnforced, isFalse);
        expect(estilo.systemNavigationBarColor?.a, 0);
        expect(estilo.systemNavigationBarIconBrightness, botones);
      }

      comprobar();
      // La barra de la app llega hasta abajo del todo.
      expect(tester.getRect(find.byType(NavigationBar)).bottom, 844);

      abrirPildora(tester.element(find.byType(NavigationBar)), 3);
      await asentar(tester);
      comprobar();
      // Y su botón, por encima de los de Android.
      expect(
        tester.getRect(find.byKey(const ValueKey('pildora_siguiente'))).bottom,
        lessThanOrEqualTo(844 - 48),
      );
    });
  }
}
