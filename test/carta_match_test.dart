import 'package:conocimiento_app_mobile/models/match.dart';
import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/theme/icono_rama.dart';
import 'package:conocimiento_app_mobile/widgets/carta_match.dart';
import 'package:conocimiento_app_mobile/widgets/dibujo_portada.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

final _gancho = find.textContaining('Gancho 7');
final _si = find.byKey(const ValueKey('match_si'));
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
    TarjetaMatch? siguiente,
    VoidCallback? alDeshacer,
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
                siguiente: siguiente,
                alDeshacer: alDeshacer,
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
      (_si, DecisionMatch.si),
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

  testWidgets('deslizar a la derecha es un corazón, y a la izquierda, una ✕', (
    tester,
  ) async {
    await montar(tester);
    await tester.drag(_gancho, const Offset(200, 0));
    await _salir(tester);
    expect(decisiones, [DecisionMatch.si]);

    decisiones.clear();
    await tester.pumpWidget(const SizedBox());
    await montar(tester);
    await tester.drag(_gancho, const Offset(-200, 0));
    await _salir(tester);
    expect(decisiones, [DecisionMatch.no]);
  });

  testWidgets('un tirón corto y rápido también decide', (tester) async {
    await montar(tester);
    await tester.fling(_gancho, const Offset(-70, 0), 1500);
    await _salir(tester);
    expect(decisiones, [DecisionMatch.no]);
  });

  testWidgets('al arrastrar sale su sello y asoma la siguiente', (
    tester,
  ) async {
    final l = await textos();
    await montar(tester, siguiente: tarjetaPrueba(8));
    final debajo = find.textContaining('Gancho 8');
    expect(debajo, findsNothing);

    final dedo = await tester.startGesture(tester.getCenter(_gancho));
    for (var i = 0; i < 6; i++) {
      await dedo.moveBy(const Offset(20, 5));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(l.matchSelloSi), findsOneWidget);
    expect(find.text(l.matchSelloNo), findsNothing);
    expect(debajo, findsOneWidget);

    for (var i = 0; i < 9; i++) {
      await dedo.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(l.matchSelloSi), findsNothing);
    expect(find.text(l.matchSelloNo), findsOneWidget);

    // Soltada cerca del centro, no se decide nada.
    await dedo.moveBy(const Offset(40, 0));
    await tester.pump(const Duration(milliseconds: 300));
    await dedo.up();
    await _salir(tester);
    expect(decisiones, isEmpty);
    expect(debajo, findsNothing);
    expect(find.text(l.matchSelloNo), findsNothing);
  });

  testWidgets('el corazón y la ✕: redondos, grandes y con su nombre', (
    tester,
  ) async {
    final lectura = tester.ensureSemantics();
    final l = await textos();
    for (final identidad in identidadesPrueba) {
      await montar(tester, identidad: identidad, alDeshacer: () {});
      for (final (boton, nombre) in [(_si, l.matchSi), (_no, l.matchNo)]) {
        final r = tester.getSize(boton);
        expect(r.width, r.height, reason: identidad);
        expect(r.width, greaterThanOrEqualTo(64), reason: identidad);
        expect(find.byTooltip(nombre), findsOneWidget, reason: identidad);
      }
      final icono = tester.widget<Icon>(
        find.descendant(of: _si, matching: find.byType(Icon)),
      );
      expect(icono.icon, Icons.favorite_rounded);
      // Los dos, a la misma distancia del centro.
      final medio = tester.getCenter(find.byType(CartaMatch)).dx;
      expect(
        medio - tester.getCenter(_no).dx,
        moreOrLessEquals(tester.getCenter(_si).dx - medio, epsilon: 0.5),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }
    lectura.dispose();
  });

  testWidgets('volver a la anterior solo está si hay a dónde', (tester) async {
    final deshacer = find.byKey(const ValueKey('match_deshacer'));
    await montar(tester);
    expect(deshacer, findsNothing);
    var veces = 0;
    await montar(tester, alDeshacer: () => veces++);
    await tester.tap(deshacer);
    expect(veces, 1);
    expect(decisiones, isEmpty);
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
    await tester.tap(_si);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(_si, warnIfMissed: false);
    await tester.tap(_no, warnIfMissed: false);
    await _salir(tester);
    expect(decisiones, [DecisionMatch.si]);
    expect(vibraciones, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('con «quitar animaciones» se va de golpe', (tester) async {
    await montar(tester, quieta: true);
    await tester.tap(_si);
    await tester.pump();
    await tester.pump();
    expect(decisiones, [DecisionMatch.si]);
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
