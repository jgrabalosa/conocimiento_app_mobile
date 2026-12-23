import 'package:conocimiento_app_mobile/models/match.dart';
import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/theme/icono_rama.dart';
import 'package:conocimiento_app_mobile/widgets/carta_match.dart';
import 'package:conocimiento_app_mobile/widgets/dibujo_portada.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

final _gancho = find.textContaining('Gancho 7');
final _leer = find.byKey(const ValueKey('match_leer'));
final _luego = find.byKey(const ValueKey('match_luego'));
final _no = find.byKey(const ValueKey('match_no'));

Future<void> _salir(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  late List<DecisionMatch> decisiones;
  late Montaje m;

  setUp(() {
    decisiones = [];
    m = Montaje();
  });

  Future<void> montar(
    WidgetTester tester, {
    TarjetaMatch? tarjeta,
    bool quieta = false,
    Size tamano = const Size(400, 800),
    double letra = 1,
    String identidad = 'TEMA_PROFUNDIDAD',
  }) async {
    pantalla(tester, tamano: tamano, letra: letra, identidad: identidad);
    await tester.pumpWidget(
      m.pestana(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: quieta),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: CartaMatch(
                tarjeta: tarjeta ?? tarjetaPrueba(7),
                alDecidir: decisiones.add,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('cada botón decide lo suyo, y solo cuando la carta ha salido', (
    tester,
  ) async {
    for (final (boton, decision) in [
      (_leer, DecisionMatch.leer),
      (_luego, DecisionMatch.luego),
      (_no, DecisionMatch.no),
    ]) {
      decisiones.clear();
      await tester.pumpWidget(const SizedBox());
      await montar(tester);
      await tester.tap(boton);
      await tester.pump();
      expect(decisiones, isEmpty);
      await _salir(tester);
      expect(decisiones, [decision]);
    }
  });

  testWidgets('deslizar a la derecha la lee y a la izquierda no', (
    tester,
  ) async {
    await montar(tester);
    await tester.drag(_gancho, const Offset(200, 0));
    await _salir(tester);
    expect(decisiones, [DecisionMatch.leer]);

    decisiones.clear();
    await tester.pumpWidget(const SizedBox());
    await montar(tester);
    await tester.drag(_gancho, const Offset(-200, 0));
    await _salir(tester);
    expect(decisiones, [DecisionMatch.no]);
  });

  testWidgets('poco arrastre vuelve al centro, sin decidir ni vibrar', (
    tester,
  ) async {
    final vibraciones = escucharVibracion(tester);
    await montar(tester);
    final antes = tester.getTopLeft(_gancho);
    await tester.drag(_gancho, const Offset(60, 0));
    await _salir(tester);
    expect(decisiones, isEmpty);
    expect(vibraciones, isEmpty);
    expect(tester.getTopLeft(_gancho), antes);
  });

  testWidgets('dos toques seguidos: una decisión y una vibración', (
    tester,
  ) async {
    final vibraciones = escucharVibracion(tester);
    await montar(tester);
    await tester.tap(_leer);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(_leer, warnIfMissed: false);
    await tester.tap(_no, warnIfMissed: false);
    await _salir(tester);
    expect(decisiones, [DecisionMatch.leer]);
    expect(vibraciones, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('con «quitar animaciones» se va de golpe', (tester) async {
    await montar(tester, quieta: true);
    await tester.tap(_luego);
    await tester.pump();
    await tester.pump();
    expect(decisiones, [DecisionMatch.luego]);
  });

  testWidgets(
    'enseña el subtema con su cuenta, el gancho, el libro y el autor',
    (tester) async {
      await montar(tester);
      expect(find.text('Farolas 3/12 · 2 min'), findsOneWidget);
      expect(_gancho, findsOneWidget);
      expect(find.text('La farola tranquila · Ana Miga'), findsOneWidget);
    },
  );

  testWidgets('sin subtema ni libro no deja separadores sueltos', (
    tester,
  ) async {
    await montar(tester, tarjeta: tarjetaPrueba(7, subtema: null, libro: null));
    expect(find.text('2 min'), findsOneWidget);
    expect(find.text('Ana Miga'), findsOneWidget);
  });

  testWidgets('sin dibujo, el icono de su tema se ve sobre el disco', (
    tester,
  ) async {
    for (final identidad in identidadesPrueba) {
      await montar(tester, identidad: identidad);
      final icono = tester.widget<Icon>(find.byIcon(iconoDeRama('mente')));
      final color = tester
          .widget<DibujoPortada>(find.byType(DibujoPortada))
          .rama;
      expect(
        contraste(icono.color!, discoDeRama(color)),
        greaterThanOrEqualTo(3),
        reason: identidad,
      );
    }
    await montar(tester, tarjeta: tarjetaPrueba(7, portadaSvg: svgPrueba));
    expect(find.byIcon(iconoDeRama('mente')), findsNothing);
  });

  testWidgets('un dibujo roto no la rompe', (tester) async {
    await montar(
      tester,
      tarjeta: tarjetaPrueba(7, portadaSvg: '<svg>esto no es'),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(_gancho, findsOneWidget);
  });

  testWidgets('con letra ×2 no hay dibujo y el texto se desliza entero', (
    tester,
  ) async {
    await montar(tester, letra: 2, tamano: const Size(320, 640));
    expect(find.byType(DibujoPortada), findsNothing);
    final libro = find.text('La farola tranquila · Ana Miga');
    await tester.ensureVisible(libro);
    await tester.pump();
    final caja = tester.getRect(find.byType(SingleChildScrollView));
    expect(caja.contains(tester.getBottomLeft(libro)), isTrue);
  });
}
