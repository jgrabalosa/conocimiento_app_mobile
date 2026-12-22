import 'package:conocimiento_app_mobile/models/reto.dart';
import 'package:conocimiento_app_mobile/models/ruta.dart';
import 'package:conocimiento_app_mobile/screens/bandeja_screen.dart';
import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/theme/icono_rama.dart';
import 'package:conocimiento_app_mobile/theme/papel.dart';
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
  String? codigoRama = 'mente',
}) async {
  await tester.pumpWidget(
    Montaje().pestana(
      SingleChildScrollView(
        child: CartelRuta(
          ruta: ruta,
          colorRama: '#8C7BD6',
          codigoRama: codigoRama,
          nombreRama: 'Mente',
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

  testWidgets('con portada, el dibujo; sin ella, el icono de su rama', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 800));
    await _poner(tester, _ruta());
    expect(find.byType(DibujoPortada), findsOneWidget);
    expect(find.byIcon(iconoDeRama('mente')), findsNothing);
    await _poner(tester, _ruta(svg: null));
    expect(find.byType(DibujoPortada), findsOneWidget);
    expect(find.byIcon(iconoDeRama('mente')), findsOneWidget);
    expect(find.text('Una ruta de andar por casa'), findsOneWidget);
  });

  testWidgets('sin código de rama, el libro', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await _poner(tester, _ruta(svg: null), codigoRama: null);
    expect(find.byIcon(iconoDeRama(null)), findsOneWidget);
  });

  testWidgets('el icono de reserva se lee sobre el disco en las tres', (
    tester,
  ) async {
    for (final identidad in identidadesPrueba) {
      pantalla(tester, identidad: identidad, tamano: const Size(400, 800));
      await _poner(tester, _ruta(svg: null));
      final icono = tester.widget<Icon>(find.byIcon(iconoDeRama('mente')));
      final rama = tester
          .widget<Material>(
            find.descendant(
              of: find.byType(CartelRuta),
              matching: find.byType(Material),
            ),
          )
          .color!;
      expect(
        contraste(icono.color!, discoDeRama(rama)),
        greaterThanOrEqualTo(3),
        reason: identidad,
      );
    }
  });

  testWidgets('arriba, el nombre de la rama; sin empezar, no hay barra', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 800));
    await _poner(tester, _ruta(hechas: 0));
    expect(find.text('Mente'), findsOneWidget);
    expect(find.text('6 píldoras, sin empezar'), findsOneWidget);
    expect(find.textContaining('0 de'), findsNothing);
    await _poner(tester, _ruta(hechas: 2));
    expect(find.text('2 de 6'), findsOneWidget);
    expect(find.textContaining('sin empezar'), findsNothing);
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

  // Antes (T-355) era el fondo de la identidad; ahora, contestando, es el papel.
  testWidgets('el papel de la bandeja llega hasta abajo aunque haya poco', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 800));
    final m = Montaje();
    m.api.bandejaDada = Bandeja(pendientes: 1, retos: [retoPrueba()]);
    await tester.pumpWidget(m.app(const BandejaScreen()));
    await asentar(tester);
    expect(find.byType(FondoIdentidad), findsNothing);
    expect(tester.getBottomLeft(find.byType(HojaPapel)).dy, 800);
  });
}
