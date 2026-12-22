import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/theme/papel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

void main() {
  const fondosEsperados = {
    'TEMA_PROFUNDIDAD': (Color(0xFF0D1524), Color(0xFFE6E9EF)),
    'TEMA_NEOTOKYO_PLUS': (Color(0xFF120C1F), Color(0xFFECE6F4)),
    'TEMA_DULCE': (Color(0xFFFFFCF5), Color(0xFF38242F)),
  };

  tearDown(() => aplicarIdentidadEquipada('TEMA_PROFUNDIDAD'));

  for (final codigo in identidadesPrueba) {
    group('el papel en $codigo', () {
      late TokensContextuales papel;
      late TokensContextuales id;
      setUp(() {
        aplicarIdentidadEquipada(codigo);
        papel = papelAJuego();
        id = identidadEquipadaNotifier.value.tokens;
      });

      test('fondo y letra son los del papel de esa identidad', () {
        final (bg, text) = fondosEsperados[codigo]!;
        expect(papel.bg, bg);
        expect(papel.text, text);
      });

      test('cada color se lee sobre el papel y sobre su superficie', () {
        void como(String nombre, Color c, double minimo) {
          for (final fondo in [papel.bg, papel.surface]) {
            expect(
              contraste(c, fondo),
              greaterThanOrEqualTo(minimo),
              reason: '$nombre sobre ${fondo.toARGB32().toRadixString(16)}',
            );
          }
        }

        como('text', papel.text, 11);
        como('textMuted', papel.textMuted, 7);
        como('successText', papel.successText, 4.5);
        como('streakText', papel.streakText, 4.5);
        como('pointsText', papel.pointsText, 4.5);
        como('success', papel.success, 3);
        como('primaryTrazo', papel.primaryTrazo, 3);
        como('aroVacio', papel.aroVacio, 3);
      });

      test(
        'los botones no cambian: primary y tinta son los de la identidad',
        () {
          expect(papel.primary, id.primary);
          expect(papel.tinta, id.tinta);
        },
      );
    });
  }

  testWidgets('tintas: fuera de un papel, los de la identidad', (tester) async {
    pantalla(tester, identidad: 'TEMA_DULCE');
    late TokensContextuales visto;
    late BuildContext contexto;
    await tester.pumpWidget(
      Builder(
        builder: (c) {
          contexto = c;
          visto = tintas(c);
          return const SizedBox();
        },
      ),
    );
    expect(visto, same(tokens(contexto)));
  });

  testWidgets('tintas: dentro de un papel, los del papel, y el tema también', (
    tester,
  ) async {
    pantalla(tester, identidad: 'TEMA_NEOTOKYO_PLUS');
    final papel = papelAJuego();
    late TokensContextuales visto;
    late BuildContext contexto;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: HojaPapel(
          papel: papel,
          child: Builder(
            builder: (c) {
              contexto = c;
              visto = tintas(c);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(visto, same(papel));
    expect(visto.bg, isNot(tokens(contexto).bg));
    expect(Theme.of(contexto).scaffoldBackgroundColor, papel.bg);
    expect(Theme.of(contexto).colorScheme.onSurface, papel.text);
    expect(
      tester.widget<ColoredBox>(find.byType(ColoredBox).first).color,
      papel.bg,
    );
  });
}
