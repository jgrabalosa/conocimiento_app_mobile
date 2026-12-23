import 'package:conocimiento_app_mobile/screens/ajustes_screen.dart';
import 'package:conocimiento_app_mobile/services/ajustes_lectura.dart';
import 'package:conocimiento_app_mobile/theme/papel.dart';
import 'package:conocimiento_app_mobile/widgets/ajuste_aviso.dart';
import 'package:conocimiento_app_mobile/widgets/hoja_lectura.dart';
import 'package:conocimiento_app_mobile/widgets/hoja_temas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

final _muestra = find.byKey(const ValueKey('ajustes_lectura_muestra'));

Future<Montaje> _abrir(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final m = Montaje();
  await tester.pumpWidget(m.app(const AjustesScreen()));
  await asentar(tester);
  return m;
}

Color _fondo(WidgetTester tester) =>
    (tester.widget<DecoratedBox>(_muestra).decoration as ShapeDecoration)
        .color!;

double _letra(WidgetTester tester) => tester
    .widget<Text>(find.descendant(of: _muestra, matching: find.byType(Text)))
    .style!
    .fontSize!;

void main() {
  testWidgets('el recordatorio, la lectura y los temas, en ese orden', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 900));
    await _abrir(tester);
    final t = await textos();

    expect(find.byType(AjusteAviso), findsOneWidget);
    final y = [
      for (final e in [t.avisoTitulo, t.ajustesLectura, t.temasTitulo])
        tester.getCenter(find.text(e)).dy,
    ];
    expect(y, orderedEquals([...y]..sort()));
  });

  testWidgets(
    'la lectura es la del «Aa»: se cambia ahí y la muestra lo enseña',
    (tester) async {
      pantalla(tester, tamano: const Size(400, 900));
      final m = await _abrir(tester);
      final t = await textos();
      expect(find.text(t.lecturaPapelAJuego), findsOneWidget);
      expect(_letra(tester), 20);

      await tester.tap(find.byKey(const ValueKey('ajustes_lectura')));
      await asentar(tester);
      expect(find.byType(HojaLectura), findsOneWidget);
      await tester.tap(find.byKey(HojaLectura.clavePapel(Papel.sepia)));
      await tester.tap(find.byKey(HojaLectura.claveMayor));
      await asentar(tester);

      expect(
        m.servicios.lectura.value,
        const AjustesLectura(paso: 2, papel: Papel.sepia),
      );
      expect(_fondo(tester), papelDe(Papel.sepia).bg);
      expect(_letra(tester), 23);
    },
  );

  testWidgets('«Tus temas» abre su hoja', (tester) async {
    pantalla(tester, tamano: const Size(400, 900));
    await _abrir(tester);

    await tester.tap(find.byKey(const ValueKey('ajustes_temas')));
    await asentar(tester);
    expect(find.byType(HojaTemas), findsOneWidget);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('sin desbordes en $identidad, letra ×$letra, a 320', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: letra);
        await _abrir(tester);
        expect(tester.takeException(), isNull);

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('ajustes_temas')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
