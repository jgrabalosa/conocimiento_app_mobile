import 'dart:math' as math;

import 'package:conocimiento_app_mobile/models/match.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/theme/icono_rama.dart';
import 'package:conocimiento_app_mobile/widgets/carta_match.dart';
import 'package:conocimiento_app_mobile/widgets/dibujo_portada.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'montaje.dart';

final _gancho = find.textContaining('Gancho 7');
final _si = find.byKey(const ValueKey('match_si'));
final _no = find.byKey(const ValueKey('match_no'));
final _categoria = find.byKey(const ValueKey('match_categoria'));
final _dibujo = find.byType(DibujoPortada);
final _disco = find.descendant(
  of: _dibujo,
  matching: find.byWidgetPredicate(
    (w) => w is DecoratedBox && w.decoration is BoxDecoration,
  ),
);

/// Los seis temas, como los manda el servidor.
const _temas = [
  RamaRef(id: 1, codigo: 'mente', nombre: 'Mente', color: '#8C7BD6'),
  RamaRef(id: 2, codigo: 'filosofia', nombre: 'Filosofía', color: '#D9663F'),
  RamaRef(
    id: 3,
    codigo: 'productividad',
    nombre: 'Productividad',
    color: '#2F9E9A',
  ),
  RamaRef(id: 4, codigo: 'finanzas', nombre: 'Finanzas', color: '#D4A843'),
  RamaRef(id: 5, codigo: 'ciencia', nombre: 'Ciencia', color: '#5B8DEF'),
  RamaRef(
    id: 6,
    codigo: 'cuerpo-salud',
    nombre: 'Cuerpo y salud',
    color: '#7DB04B',
  ),
];

ShapeDecoration _pintura(WidgetTester tester) =>
    tester.widget<DecoratedBox>(_categoria).decoration as ShapeDecoration;

/// Lo que separa la etiqueta del disco, por su contorno de verdad. En negativo,
/// lo que lo pisa.
double _aire(WidgetTester tester) {
  final disco = tester.getRect(_disco);
  final contorno = _pintura(
    tester,
  ).shape.getOuterPath(tester.getRect(_categoria));
  var menor = double.infinity;
  for (final tramo in contorno.computeMetrics()) {
    for (var d = 0.0; d < tramo.length; d += 0.5) {
      final punto = tramo.getTangentForOffset(d)!.position;
      menor = math.min(menor, (punto - disco.center).distance);
    }
  }
  return menor - disco.width / 2;
}

Future<void> _salir(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Vacía la pantalla. Al cambiar de identidad con algo montado, el tema se anima
/// y la letra que se ve aún es la de antes.
Future<void> _vaciar(WidgetTester tester) =>
    tester.pumpWidget(const SizedBox());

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

  group('la categoría', () {
    testWidgets('arriba a la derecha, sin mover el dibujo ni el texto', (
      tester,
    ) async {
      for (final identidad in identidadesPrueba) {
        await _vaciar(tester);
        await montar(
          tester,
          identidad: identidad,
          tarjeta: tarjetaPrueba(
            7,
            rama: const RamaRef(id: 1, codigo: 'mente', color: '#8C7BD6'),
          ),
        );
        expect(_categoria, findsNothing);
        final dibujo = tester.getRect(_dibujo);
        final gancho = tester.getRect(_gancho);

        await montar(tester, identidad: identidad);
        expect(
          find.descendant(of: _categoria, matching: find.text('Mente')),
          findsOneWidget,
        );
        expect(tester.getRect(_dibujo), dibujo, reason: identidad);
        expect(tester.getRect(_gancho), gancho, reason: identidad);
        // La carta va a 16 del borde de la pantalla, de 400.
        final r = tester.getRect(_categoria);
        expect(384 - r.right, inInclusiveRange(4, 16), reason: identidad);
        expect(r.top - 16, inInclusiveRange(4, 16), reason: identidad);
      }
    });

    testWidgets('sin tema, o sin nombre, la carta queda como antes', (
      tester,
    ) async {
      for (final rama in [
        null,
        const RamaRef(id: 1),
        const RamaRef(id: 1, nombre: '  '),
      ]) {
        for (final letra in [1.0, 2.0]) {
          await montar(
            tester,
            letra: letra,
            tarjeta: tarjetaPrueba(7, rama: rama),
          );
          expect(_categoria, findsNothing);
          // La cuenta, el gancho y el libro: nada más.
          expect(
            find.descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Text),
            ),
            findsNWidgets(3),
          );
        }
      }
    });

    testWidgets('se lee sobre su fondo en las seis y en cada identidad', (
      tester,
    ) async {
      for (final identidad in identidadesPrueba) {
        await _vaciar(tester);
        for (final rama in _temas) {
          await montar(
            tester,
            identidad: identidad,
            tarjeta: tarjetaPrueba(7, rama: rama),
          );
          final letra = tester.widget<Text>(find.text(rama.nombre));
          expect(
            contraste(letra.style!.color!, _pintura(tester).color!),
            greaterThanOrEqualTo(4.5),
            reason: '${rama.nombre} en $identidad',
          );
        }
      }
    });

    testWidgets('se va con la carta, y la de debajo lleva la suya', (
      tester,
    ) async {
      await montar(tester, siguiente: tarjetaPrueba(8, rama: _temas.last));
      final antes = tester.getCenter(_categoria);
      final dedo = await tester.startGesture(tester.getCenter(_gancho));
      await dedo.moveBy(const Offset(60, 0));
      await tester.pump();
      expect(tester.getCenter(find.text('Mente')).dx, greaterThan(antes.dx));
      expect(find.text('Cuerpo y salud'), findsOneWidget);
      await dedo.up();
      await _salir(tester);
    });

    testWidgets('TalkBack la lee una vez, con la carta y antes del subtema', (
      tester,
    ) async {
      final lectura = tester.ensureSemantics();
      for (final letra in [1.0, 2.0]) {
        await montar(tester, letra: letra);
        expect(
          tester.getSemantics(_gancho).label,
          allOf(
            startsWith('Mente\nFarolas 3/12'),
            contains('Gancho 7'),
            contains('Ana Miga'),
          ),
          reason: '×$letra',
        );
        final todo = tester.semantics
            .simulatedAccessibilityTraversal()
            .map((n) => n.label)
            .join('\n');
        expect('Mente'.allMatches(todo), hasLength(1), reason: '×$letra');
      }
      lectura.dispose();
    });

    testWidgets('sin dibujo es una línea más, encima del subtema', (
      tester,
    ) async {
      for (final identidad in identidadesPrueba) {
        await _vaciar(tester);
        for (final (tamano, letra) in [
          (const Size(320, 640), 2.0),
          (const Size(393, 420), 1.0),
        ]) {
          await montar(
            tester,
            identidad: identidad,
            tamano: tamano,
            letra: letra,
            tarjeta: tarjetaPrueba(7, rama: _temas.last),
          );
          expect(_dibujo, findsNothing);
          expect(_categoria, findsNothing);
          final nombre = tester.getRect(find.text('Cuerpo y salud'));
          final cuenta = tester.getRect(find.textContaining('Farolas 3/12'));
          expect(nombre.bottom, lessThanOrEqualTo(cuenta.top));
          expect(nombre.left, cuenta.left);
          expect(tester.takeException(), isNull);
        }
      }
    });
  });

  // Con las letras de verdad: en la de los tests cada letra es un cuadrado y todo
  // mide de más.
  group('la categoría, medida', () {
    Future<void> montarMedida(
      WidgetTester tester,
      RamaRef rama, {
      required String identidad,
      required Size tamano,
      double letra = 1,
    }) async {
      await _vaciar(tester);
      await montar(
        tester,
        identidad: identidad,
        tamano: tamano,
        letra: letra,
        tarjeta: tarjetaPrueba(7, rama: rama),
      );
      await tester.runAsync(GoogleFonts.pendingFonts);
      await tester.pump();
    }

    testWidgets('no pisa el disco a 360 ni a 393; a 320, como mucho lo roza', (
      tester,
    ) async {
      for (final identidad in identidadesPrueba) {
        for (final ancho in [320.0, 360.0, 393.0]) {
          for (final rama in _temas) {
            final caso = '${rama.nombre} a $ancho en $identidad';
            Future<void> conAlto(double alto) => montarMedida(
              tester,
              rama,
              identidad: identidad,
              tamano: Size(ancho, alto),
            );
            // El peor: el disco, todo lo ancho que puede ser y pegado arriba.
            await conAlto(900);
            final sobra = tester.getRect(_disco).top - 32;
            await conAlto(900 - sobra * 2);
            final disco = tester.getRect(_disco);
            expect(disco.top, moreOrLessEquals(32, epsilon: 0.1), reason: caso);
            expect(
              disco.width,
              moreOrLessEquals((ancho - 32) * 0.86, epsilon: 0.1),
              reason: caso,
            );
            expect(
              _aire(tester),
              greaterThan(ancho < 360 ? -5 : 0),
              reason: caso,
            );
          }
        }
      }
    });

    testWidgets('crece con la letra del móvil, hasta un tope', (tester) async {
      for (final identidad in identidadesPrueba) {
        Future<double> alto(double letra) async {
          await montarMedida(
            tester,
            _temas.last,
            identidad: identidad,
            tamano: const Size(393, 800),
            letra: letra,
          );
          return tester.getSize(find.text('Cuerpo y salud')).height;
        }

        final normal = await alto(1);
        expect(await alto(1.3), greaterThan(normal * 1.2), reason: identidad);
        expect(await alto(1.5), lessThan(normal * 1.45), reason: identidad);
      }
    });

    testWidgets('dentro de la carta y sin tocar el texto, en cualquier móvil', (
      tester,
    ) async {
      for (final identidad in identidadesPrueba) {
        for (final ancho in [320.0, 360.0, 393.0]) {
          for (final letra in [1.0, 1.3, 1.5]) {
            for (final nombre in [
              'Cuerpo y salud',
              'Un tema con un nombre larguísimo que no cabe en ninguna carta',
            ]) {
              final caso = '$nombre a $ancho ×$letra en $identidad';
              await montarMedida(
                tester,
                RamaRef(id: 9, nombre: nombre),
                identidad: identidad,
                tamano: Size(ancho, 640),
                letra: letra,
              );
              expect(tester.takeException(), isNull, reason: caso);
              final r = tester.getRect(_categoria);
              expect(r.left, greaterThanOrEqualTo(16), reason: caso);
              expect(r.right, lessThanOrEqualTo(ancho - 16), reason: caso);
              expect(
                r.bottom,
                lessThan(
                  tester.getRect(find.byType(SingleChildScrollView)).top,
                ),
                reason: caso,
              );
            }
          }
        }
      }
    });
  });
}
