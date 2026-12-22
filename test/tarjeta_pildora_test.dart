import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/theme/icono_rama.dart';
import 'package:conocimiento_app_mobile/widgets/dibujo_portada.dart';
import 'package:conocimiento_app_mobile/widgets/tarjeta_pildora.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

final _pildora = resumenPrueba(
  id: 7,
  gancho: '¿Por qué el cielo es azul?',
  titulo: 'El azul de arriba',
);

/// Deja que la tarjeta salga: un fotograma para arrancar y otro que pasa de
/// la duración de la salida.
Future<void> _salir(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  late int matches;
  late int descartes;
  late Montaje m;

  setUp(() {
    matches = 0;
    descartes = 0;
    m = Montaje();
  });

  Widget app({
    String? portadaSvg,
    MediaQueryData? medios,
    PildoraResumen? pildora,
  }) {
    Widget tarjeta = Padding(
      padding: const EdgeInsets.all(16),
      child: TarjetaPildora(
        pildora: pildora ?? _pildora,
        portadaSvg: portadaSvg,
        onMatch: () => matches++,
        onDescartar: () => descartes++,
      ),
    );
    if (medios != null) {
      tarjeta = MediaQuery(data: medios, child: tarjeta);
    }
    return m.pestana(tarjeta);
  }

  testWidgets('«Para leer» dispara onMatch y sólo onMatch', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(app());

    await tester.tap(find.text('Para leer'));
    await _salir(tester);

    expect(matches, 1);
    expect(descartes, 0);
  });

  testWidgets('«Paso» dispara onDescartar y sólo onDescartar', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(app());

    await tester.tap(find.text('Paso'));
    await _salir(tester);

    expect(descartes, 1);
    expect(matches, 0);
  });

  testWidgets('el callback espera a que la tarjeta salga de pantalla', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(app());

    await tester.tap(find.text('Para leer'));
    await tester.pump();
    expect(matches, 0);

    await _salir(tester);
    expect(matches, 1);
  });

  testWidgets('una tarjeta decide una sola vez', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(app());

    await tester.tap(find.text('Para leer'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Para leer'), warnIfMissed: false);
    await tester.tap(find.text('Paso'), warnIfMissed: false);
    await _salir(tester);

    expect(matches, 1);
    expect(descartes, 0);
  });

  testWidgets('arrastrar 200 a la derecha decide «Para leer»', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(app());

    await tester.drag(
      find.text('¿Por qué el cielo es azul?'),
      const Offset(200, 0),
    );
    await _salir(tester);

    expect(matches, 1);
    expect(descartes, 0);
  });

  testWidgets('el botón vibra una vez', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    final vibraciones = escucharVibracion(tester);
    await tester.pumpWidget(app());

    await tester.tap(find.text('Para leer'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Para leer'), warnIfMissed: false);
    await _salir(tester);

    expect(vibraciones, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('arrastrar 200 vibra una vez', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    final vibraciones = escucharVibracion(tester);
    await tester.pumpWidget(app());

    await tester.drag(
      find.text('¿Por qué el cielo es azul?'),
      const Offset(200, 0),
    );
    await _salir(tester);

    expect(vibraciones, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('arrastrar 40 y soltar no vibra', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    final vibraciones = escucharVibracion(tester);
    await tester.pumpWidget(app());

    await tester.drag(
      find.text('¿Por qué el cielo es azul?'),
      const Offset(40, 0),
    );
    await _salir(tester);

    expect(matches, 0);
    expect(vibraciones, isEmpty);
  });

  testWidgets('enseña la rama, los minutos y el gancho', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(app());

    expect(find.text('Mente · 2 min'), findsOneWidget);
    expect(find.text('¿Por qué el cielo es azul?'), findsOneWidget);
  });

  testWidgets('con portadaSvg hay dibujo; sin él, el icono de su rama', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(app(portadaSvg: svgPrueba));
    expect(find.byType(DibujoPortada), findsOneWidget);
    expect(find.byIcon(iconoDeRama('mente')), findsNothing);

    await tester.pumpWidget(app());
    expect(find.byType(DibujoPortada), findsOneWidget);
    expect(find.byIcon(iconoDeRama('mente')), findsOneWidget);
  });

  testWidgets('sin dibujo, el icono se lee sobre el disco en las tres', (
    tester,
  ) async {
    for (final identidad in identidadesPrueba) {
      pantalla(tester, identidad: identidad, tamano: const Size(400, 800));
      await tester.pumpWidget(app());
      final icono = tester.widget<Icon>(find.byIcon(iconoDeRama('mente')));
      final rama = tester
          .widget<DecoratedBox>(
            find
                .ancestor(
                  of: find.byType(DibujoPortada),
                  matching: find.byType(DecoratedBox),
                )
                .last,
          )
          .decoration;
      final color = (rama as ShapeDecoration).color!;
      expect(
        contraste(icono.color!, discoDeRama(color)),
        greaterThanOrEqualTo(3),
        reason: identidad,
      );
    }
  });

  testWidgets('el botón de descartar ya no va en rojo', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(app());
    final boton = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Paso'),
    );
    expect(boton.style?.foregroundColor, isNull);
    expect(boton.style?.side, isNull);
  });

  testWidgets('con un SVG roto no hay excepción', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(app(portadaSvg: '<svg>esto no es'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(find.text('¿Por qué el cielo es azul?'), findsOneWidget);
  });

  testWidgets('ninguna imagen de red', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(app(portadaSvg: svgPrueba));

    final redes = find.byWidgetPredicate(
      (w) => w is Image && w.image is NetworkImage,
    );
    expect(redes, findsNothing);
  });

  testWidgets('con «reducir movimiento» avisa tras un pump', (tester) async {
    pantalla(tester, tamano: const Size(400, 800));
    await tester.pumpWidget(
      app(medios: const MediaQueryData(disableAnimations: true)),
    );

    await tester.tap(find.text('Para leer'));
    await tester.pump();
    await tester.pump();

    expect(matches, 1);
  });
}
