import 'package:conocimiento_app_mobile/models/preferencia_categoria.dart';
import 'package:conocimiento_app_mobile/screens/ramas_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

Finder _rama(int id) => find.byKey(ValueKey('rama_$id'));

bool _encendida(WidgetTester tester, int id) => tester
    .widget<Switch>(
      find.descendant(of: _rama(id), matching: find.byType(Switch)),
    )
    .value;

Future<Montaje> _montar(
  WidgetTester tester, {
  List<String> estados = const ['QUIERE', 'QUIERE', 'QUIERE'],
}) async {
  final m = Montaje();
  m.api.categoriasDadas = categoriasPrueba;
  m.api.preferenciasDadas = [
    for (final (i, e) in estados.indexed)
      PreferenciaCategoria(categoriaId: i + 1, nombre: 'r', estado: e),
  ];
  await tester.pumpWidget(m.app(const RamasScreen()));
  await asentar(tester);
  return m;
}

void main() {
  testWidgets('apagar una la guarda al momento, con las demás encendidas', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = await _montar(tester);
    expect([1, 2, 3].map((i) => _encendida(tester, i)), everyElement(isTrue));
    await tester.tap(_rama(2));
    await asentar(tester);
    expect(_encendida(tester, 2), isFalse);
    expect(m.api.preferenciasGuardadas.single.map((p) => p.estado), [
      'QUIERE',
      'NO_QUIERE',
      'QUIERE',
    ]);
  });

  testWidgets('la última no se apaga', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = await _montar(
      tester,
      estados: ['NO_QUIERE', 'QUIERE', 'NEUTRAL'],
    );
    await tester.tap(_rama(2));
    await asentar(tester);
    expect(_encendida(tester, 2), isTrue);
    expect(m.api.preferenciasGuardadas, isEmpty);
    expect(find.text((await textos()).ramasFaltaUna), findsOneWidget);
  });

  testWidgets('si no se guarda, vuelve a como estaba y avisa', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = await _montar(tester);
    m.api.errores['guardarPreferencias'] = sinRed;
    await tester.tap(_rama(1));
    await asentar(tester);
    expect(_encendida(tester, 1), isTrue);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('sin red, el error y Reintentar', (tester) async {
    final m = Montaje();
    m.api.categoriasDadas = categoriasPrueba;
    m.api.errores['preferencias'] = sinRed;
    await tester.pumpWidget(m.app(const RamasScreen()));
    await asentar(tester);
    m.api.errores.clear();
    await tester.tap(find.text((await textos()).errorReintentar));
    await asentar(tester);
    expect(_rama(1), findsOneWidget);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('$identidad con letra ×$letra a 320 sin desbordes', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: letra);
        await _montar(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
