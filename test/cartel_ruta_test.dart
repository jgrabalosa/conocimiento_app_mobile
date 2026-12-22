import 'package:conocimiento_app_mobile/models/reto.dart';
import 'package:conocimiento_app_mobile/models/ruta.dart';
import 'package:conocimiento_app_mobile/screens/bandeja_screen.dart';
import 'package:conocimiento_app_mobile/widgets/cartel_ruta.dart';
import 'package:conocimiento_app_mobile/widgets/dibujo_portada.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

RutaResumen _ruta({String? svg = svgPrueba, int hechas = 2}) => RutaResumen(
  id: 3,
  titulo: 'Una ruta de andar por casa',
  descripcion: 'Un recorrido corto por lo cotidiano, sin prisa.',
  hechas: hechas,
  total: 6,
  portadaSvg: svg,
);

Future<void> _poner(
  WidgetTester tester,
  RutaResumen ruta, {
  VoidCallback? alTocar,
  bool conTitulo = true,
}) async {
  await tester.pumpWidget(
    Montaje().pestana(
      SingleChildScrollView(
        child: CartelRuta(
          ruta: ruta,
          colorRama: '#8C7BD6',
          alTocar: alTocar,
          conTitulo: conTitulo,
        ),
      ),
    ),
  );
  await asentar(tester);
}

void main() {
  test('portadaSvg llega del servidor, y puede faltar', () {
    expect(
      RutaResumen.fromJson(const {'id': 1, 'portadaSvg': '<svg/>'}).portadaSvg,
      '<svg/>',
    );
    expect(RutaResumen.fromJson(const {'id': 1}).portadaSvg, isNull);
  });

  testWidgets('con portada, el dibujo; sin ella, solo el texto', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 800));
    await _poner(tester, _ruta());
    expect(find.byType(DibujoPortada), findsOneWidget);
    await _poner(tester, _ruta(svg: null));
    expect(find.byType(DibujoPortada), findsNothing);
    expect(find.text('Una ruta de andar por casa'), findsOneWidget);
  });

  testWidgets('de cabecera no repite el título ni se toca', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await _poner(tester, _ruta(), conTitulo: false);
    expect(find.text('Una ruta de andar por casa'), findsNothing);
    expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
  });

  testWidgets('se toca entero', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    var toques = 0;
    await _poner(tester, _ruta(), alTocar: () => toques++);
    await tester.tap(find.byType(DibujoPortada));
    expect(toques, 1);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('cabe a 320 en $identidad con letra ×$letra', (tester) async {
        pantalla(tester, identidad: identidad, letra: letra);
        await _poner(tester, _ruta(hechas: 6));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('el fondo de la identidad llega hasta abajo aunque haya poco', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 800));
    final m = Montaje();
    m.api.bandejaDada = Bandeja(pendientes: 1, retos: [retoPrueba()]);
    await tester.pumpWidget(m.app(const BandejaScreen()));
    await asentar(tester);
    expect(tester.getBottomLeft(find.byType(FondoIdentidad)).dy, 800);
  });
}
