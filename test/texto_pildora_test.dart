import 'package:conocimiento_app_mobile/widgets/texto_pildora.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

/// Los trozos de texto con estilo propio de lo que pinta [TextoPildora], con su
/// estilo ya heredado de arriba abajo.
List<(String, TextStyle)> trozos(WidgetTester tester) {
  final salida = <(String, TextStyle)>[];
  for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
    void visitar(InlineSpan s, TextStyle heredado) {
      if (s is! TextSpan) return;
      final estilo = heredado.merge(s.style);
      if (s.text != null && s.text!.trim().isNotEmpty) {
        salida.add((s.text!, estilo));
      }
      for (final h in s.children ?? const <InlineSpan>[]) {
        visitar(h, estilo);
      }
    }

    visitar(rich.text, const TextStyle());
  }
  return salida;
}

Future<void> montar(
  WidgetTester tester,
  String texto, {
  TextStyle? estilo,
}) async {
  await tester.pumpWidget(
    Montaje().app(Scaffold(body: TextoPildora(texto, estilo: estilo))),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  for (final codigo in identidadesPrueba) {
    group('el texto de la píldora en $codigo', () {
      testWidgets('va en Literata a 20, con 1,5 de interlineado', (
        tester,
      ) async {
        pantalla(tester, identidad: codigo);
        await montar(tester, 'Una noche en vela tampoco hace una vida triste.');
        final (_, e) = trozos(tester).single;
        expect(e.fontFamily, 'Literata');
        expect(e.fontSize, 20);
        expect(e.height, 1.5);
        expect(e.fontWeight, FontWeight.w400);
        expect(e.fontStyle, isNot(FontStyle.italic));
        expect(e.letterSpacing ?? 0, 0);
      });

      testWidgets('la negrita es Literata de 700 y la cursiva, su cursiva', (
        tester,
      ) async {
        pantalla(tester, identidad: codigo);
        await montar(tester, 'Normal, **fuerte** y _suave_.');
        final t = {for (final (s, e) in trozos(tester)) s: e};
        expect(t['fuerte']!.fontFamily, 'Literata');
        expect(t['fuerte']!.fontWeight, FontWeight.w700);
        expect(t['fuerte']!.fontSize, 20);
        expect(t['suave']!.fontFamily, 'Literata');
        expect(t['suave']!.fontStyle, FontStyle.italic);
        expect(t['suave']!.fontWeight, FontWeight.w400);
        expect(t['Normal, ']!.fontWeight, FontWeight.w400);
      });

      testWidgets('ni Caveat ni otra letra de la identidad en el texto', (
        tester,
      ) async {
        pantalla(tester, identidad: codigo);
        await montar(tester, 'Hola **mundo** y _todos_.\n\nOtro párrafo.');
        for (final (s, e) in trozos(tester)) {
          expect(e.fontFamily, 'Literata', reason: s);
          expect(e.fontFamily, isNot(contains('Caveat')), reason: s);
        }
      });

      testWidgets('16 entre párrafos y a la izquierda', (tester) async {
        pantalla(tester, identidad: codigo);
        await montar(tester, 'Uno.\n\nDos.');
        final uno = tester.getRect(find.textContaining('Uno'));
        final dos = tester.getRect(find.textContaining('Dos'));
        // El hueco entre los dos renglones es la altura del renglón más 16.
        expect(dos.top - uno.bottom, closeTo(16, 0.5));
        expect(uno.left, dos.left);
        final rich = tester.widget<RichText>(find.byType(RichText).first);
        expect(rich.textAlign, anyOf(TextAlign.start, TextAlign.left));
      });
    });
  }

  testWidgets('con un estilo de fuera, la negrita sale con el fichero de su '
      'peso', (tester) async {
    pantalla(tester, identidad: 'TEMA_PROFUNDIDAD');
    late TextStyle titular;
    await tester.pumpWidget(
      Montaje().app(
        Builder(
          builder: (c) {
            titular = Theme.of(c).textTheme.headlineLarge!;
            return Scaffold(
              body: TextoPildora('Una **idea** clara', estilo: titular),
            );
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final t = {for (final (s, e) in trozos(tester)) s: e};
    final fuerte = t['idea']!;
    expect(fuerte.fontWeight, FontWeight.w700);
    // El fichero de la negrita (SpaceGrotesk_700), no el regular con el número
    // cambiado.
    expect(fuerte.fontFamily, contains('700'));
    expect(fuerte.fontFamily, startsWith('SpaceGrotesk'));
  });

  testWidgets('con un estilo de fuera y peso corriente, la negrita no se '
      'queda en el fichero regular', (tester) async {
    pantalla(tester, identidad: 'TEMA_PROFUNDIDAD');
    await tester.pumpWidget(
      Montaje().app(
        Builder(
          builder: (c) => Scaffold(
            body: TextoPildora(
              'Una **idea** clara',
              // La letra de lectura de la identidad: Manrope regular.
              estilo: Theme.of(c).textTheme.bodyLarge,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final t = {for (final (s, e) in trozos(tester)) s: e};
    expect(t['Una ']!.fontFamily, 'Manrope_regular');
    expect(t['idea']!.fontWeight, FontWeight.w700);
    expect(t['idea']!.fontFamily, 'Manrope_700');
  });
}
