import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

void main() {
  test('contraste mide como WCAG', () {
    expect(contraste(Colors.white, Colors.black), closeTo(21, 0.01));
    expect(contraste(Colors.white, Colors.white), 1);
    expect(
      contraste(const Color(0xFF777777), Colors.white),
      closeTo(4.48, 0.01),
    );
  });

  test('ajustarContraste no toca el que ya llega y conserva el tono', () {
    expect(ajustarContraste(Colors.white, [Colors.black]), Colors.white);
    const azul = Color(0xFF1F3C88);
    final claro = ajustarContraste(azul, [const Color(0xFF070D19)]);
    expect(claro, isNot(azul));
    expect(
      HSLColor.fromColor(claro).hue,
      closeTo(HSLColor.fromColor(azul).hue, 2),
    );
  });

  // Los de los cuatro temas de la app.
  const temas = ['#D9663F', '#8C7BD6', '#2F9E9A', '#D4A843'];
  // Y claros, oscuros, chillones y los dos extremos.
  const hex = [
    ...temas,
    '#FFE600',
    '#0A1628',
    '#7A0019',
    '#777777',
    '#000000',
    '#FFFFFF',
  ];
  for (final codigo in identidadesPrueba) {
    testWidgets('los cuatro temas se distinguen entre ellos y del acento en '
        '$codigo', (tester) async {
      pantalla(tester, identidad: codigo);
      late BuildContext context;
      await tester.pumpWidget(
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      );
      double tono(Color c) => HSLColor.fromColor(c).hue;
      final tonos = {
        for (final h in temas) h: tono(colorDeRama(context, h)),
        'acento': tono(tokens(context).primary),
      }.entries.toList();
      for (final (i, a) in tonos.indexed) {
        for (final b in tonos.skip(i + 1)) {
          final d = (a.value - b.value).abs();
          expect(
            d > 180 ? 360 - d : d,
            greaterThan(20),
            reason: '${a.key} y ${b.key}',
          );
        }
      }
    });

    testWidgets('el color de la rama se lee en $codigo', (tester) async {
      pantalla(tester, identidad: codigo);
      late BuildContext context;
      await tester.pumpWidget(
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      );
      final t = tokens(context);
      for (final h in [...hex, null, '', 'rojo', '#12', '#GGGGGG']) {
        final rama = colorDeRama(context, h);
        expect(contraste(rama, t.bg), greaterThanOrEqualTo(4.5), reason: '$h');
        expect(
          contraste(rama, t.surface),
          greaterThanOrEqualTo(4.5),
          reason: '$h',
        );
        expect(
          contraste(sobreRama(rama), rama),
          greaterThanOrEqualTo(4.5),
          reason: '$h',
        );
        final p = ColoresDibujo.portada(rama);
        // Es figura, no letra.
        final disco = discoDeRama(rama);
        for (final figura in [p.texto, p.acento, p.exito]) {
          expect(contraste(figura, disco), greaterThanOrEqualTo(3));
        }
        // Lo que asoma del disco también se ve, con los cuatro temas.
        if (temas.contains(h)) {
          expect(contraste(p.texto, rama), greaterThanOrEqualTo(3));
        }
      }
      // Sin color, o roto: el acento de la identidad.
      expect(colorDeRama(context, 'rojo'), colorDeRama(context, null));
      expect(
        colorDeRama(context, null),
        ajustarContraste(t.primary, [t.bg, t.surface]),
      );
    });
  }
}
