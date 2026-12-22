import 'package:conocimiento_app_mobile/models/hoy.dart';
import 'package:conocimiento_app_mobile/screens/entrada_screen.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

void main() {
  testWidgets('recién elegidas las ramas se abre la entrada, no una píldora', (
    tester,
  ) async {
    pantalla(tester);
    final m = Montaje();
    m.api.hoyDado = Hoy(siguiente: resumenPrueba());
    m.api.pildorasDadas = {3: pildoraPrueba()};
    await tester.pumpWidget(m.app(const HomeShell(abrirPrimera: true)));
    await asentar(tester);
    expect(find.byType(EntradaScreen), findsOneWidget);
    expect(find.byType(PildoraScreen), findsNothing);
  });

  testWidgets('sin portadas, tras Nori se abre la primera píldora de Hoy', (
    tester,
  ) async {
    pantalla(tester);
    final m = Montaje();
    m.api.hoyDado = Hoy(siguiente: resumenPrueba());
    m.api.pildorasDadas = {3: pildoraPrueba()};
    await tester.pumpWidget(m.app(const HomeShell(abrirPrimera: true)));
    await asentar(tester);
    await tester.tap(find.byKey(const ValueKey('entrada_vamos')));
    await asentar(tester);
    expect(find.byType(PildoraScreen), findsOneWidget);
    expect(m.api.llamadas, contains('pildora 3'));
  });

  testWidgets('sin red, o sin abrirPrimera, se queda en Hoy', (tester) async {
    pantalla(tester);
    final m = Montaje()..api.errores['hoy'] = sinRed;
    await tester.pumpWidget(m.app(const HomeShell(abrirPrimera: true)));
    await asentar(tester);
    expect(find.byType(PildoraScreen), findsNothing);
    final n = Montaje()..api.hoyDado = Hoy(siguiente: resumenPrueba());
    await tester.pumpWidget(n.app(const HomeShell()));
    await asentar(tester);
    expect(find.byType(PildoraScreen), findsNothing);
  });
}
