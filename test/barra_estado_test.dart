import 'package:conocimiento_app_mobile/main.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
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

Brightness? _iconos() => SystemChrome.latestStyle?.statusBarIconBrightness;

void main() {
  http.runWithClient(
    () => ApiServiceCore.cliente,
    () => MockClient((_) async => http.Response('{}', 404)),
  );

  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (identidad, enLaApp) in const [
    ('TEMA_PROFUNDIDAD', Brightness.light),
    ('TEMA_NEOTOKYO_PLUS', Brightness.light),
    ('TEMA_DULCE', Brightness.dark),
  ]) {
    testWidgets('la hora se lee en $identidad: en la app, en una pantalla con '
        'barra, en el cuarto y al volver', (tester) async {
      pantalla(tester, identidad: identidad, tamano: const Size(400, 800));
      tester.view.padding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.resetPadding);
      final m = Montaje();
      await tester.pumpWidget(
        ConocimientoApp(servicios: m.servicios, home: const HomeShell()),
      );
      await asentar(tester);
      expect(_iconos(), enLaApp, reason: 'el shell');

      final navegador = nordayNavigatorKey.currentState!;
      navegador.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(appBar: AppBar(title: const Text('Una'))),
        ),
      );
      await asentar(tester);
      expect(_iconos(), enLaApp, reason: 'con AppBar');
      navegador.pop();
      await asentar(tester);

      final t = await textos();
      await tester.tap(_enBarra(t.navNori));
      await asentar(tester);
      expect(_iconos(), Brightness.dark, reason: 'el techo es crema');
      await tester.tap(_enBarra(t.navMatch));
      await asentar(tester);
      expect(_iconos(), enLaApp, reason: 'al volver');
    });
  }
}
