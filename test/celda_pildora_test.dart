import 'package:conocimiento_app_mobile/models/biblioteca.dart';
import 'package:conocimiento_app_mobile/widgets/celda_pildora.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

void main() {
  testWidgets('con la letra grande, el título sale entero', (tester) async {
    pantalla(tester, letra: 2);
    const titulo = 'El estoico que sí sentía, y otros nueve que tampoco';
    await tester.pumpWidget(
      Montaje().app(
        Scaffold(
          body: SizedBox(
            width: 140,
            child: SingleChildScrollView(
              child: CeldaPildora(
                celda: const Celda(
                  id: 1,
                  estado: EstadoCelda.leida,
                  abierta: true,
                  titulo: titulo,
                ),
                tema: const TemaColeccion(
                  id: 1,
                  codigo: 'filosofia',
                  nombre: 'Filosofía',
                  colecciones: [],
                ),
                alTocar: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await asentar(tester);
    final parrafo = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(titulo), matching: find.byType(RichText)),
    );
    expect(parrafo.size.height, greaterThan(100));
    expect(parrafo.didExceedMaxLines, isFalse);
  });
}
