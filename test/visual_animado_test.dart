import 'dart:ui' as ui;

import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/widgets/visual_animado.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

import 'montaje.dart';

const _azul = Color(0xFF0000FF);
const _verde = Color(0xFF00FF00);
const _amarillo = Color(0xFFFFFF00);
const _lila = Color(0xFFFF00FF);
const _clave = ValueKey('marco');

Widget _montar(
  Montaje m, {
  String json = animacionPrueba,
  bool activo = true,
  Color texto = _azul,
}) => m.app(
  Scaffold(
    body: Center(
      child: RepaintBoundary(
        key: _clave,
        child: SizedBox(
          width: 200,
          child: VisualAnimado(
            json: json,
            quieto: const Text('quieto'),
            activo: activo,
            colores: ColoresDibujo(
              texto: texto,
              acento: _verde,
              exito: _amarillo,
            ),
          ),
        ),
      ),
    ),
  ),
);

Finder get _lottie => find.byType(Lottie);
Finder get _boton => find.byKey(const ValueKey('visual_pausar'));

double _valor(WidgetTester tester) =>
    tester.widget<Lottie>(_lottie).controller!.value;

Future<Map<int, int>> _pixeles(WidgetTester tester) async {
  final cuenta = <int, int>{};
  await tester.runAsync(() async {
    final marco = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_clave),
    );
    final imagen = await marco.toImage();
    final datos = await imagen.toByteData(format: ui.ImageByteFormat.rawRgba);
    for (var i = 0; i < datos!.lengthInBytes; i += 4) {
      final p = datos.getUint32(i);
      cuenta[p] = (cuenta[p] ?? 0) + 1;
    }
  });
  return cuenta;
}

int _rgba(Color c) =>
    ((c.r * 255).round() << 24) |
    ((c.g * 255).round() << 16) |
    ((c.b * 255).round() << 8) |
    0xFF;

void main() {
  testWidgets('los colores son los de la identidad, no los del fichero', (
    tester,
  ) async {
    pantalla(tester);
    final m = Montaje();
    await tester.pumpWidget(_montar(m));
    await tester.pump(const Duration(milliseconds: 100));
    var px = await _pixeles(tester);
    for (final c in [_azul, _verde, _amarillo]) {
      expect(px[_rgba(c)] ?? 0, greaterThan(50), reason: '$c');
    }
    expect(px[0xFF0000FF] ?? 0, 0);
    await tester.pumpWidget(_montar(m, texto: _lila));
    await tester.pump(const Duration(milliseconds: 100));
    px = await _pixeles(tester);
    expect(px[_rgba(_lila)] ?? 0, greaterThan(50));
    expect(px[_rgba(_azul)] ?? 0, 0);
    expect(px[0xFF0000FF] ?? 0, 0);
  });

  testWidgets('se mueve, Pausar lo clava y Mover lo sigue', (tester) async {
    pantalla(tester);
    await tester.pumpWidget(_montar(Montaje()));
    await tester.pump();
    final v0 = _valor(tester);
    await tester.pump(const Duration(milliseconds: 500));
    final v1 = _valor(tester);
    expect(v1, greaterThan(v0));
    expect(find.text('Pausar'), findsOneWidget);
    await tester.tap(_boton);
    await tester.pump();
    final v2 = _valor(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect(_valor(tester), v2);
    expect(find.text('Mover'), findsOneWidget);
    await tester.tap(_boton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_valor(tester), greaterThan(v2));
    expect(find.text('Pausar'), findsOneWidget);
  });

  testWidgets('con activo: false se para, y con true sigue', (tester) async {
    pantalla(tester);
    final m = Montaje();
    await tester.pumpWidget(_montar(m));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(_montar(m, activo: false));
    await tester.pump();
    final v = _valor(tester);
    expect(v, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_valor(tester), v);
    await tester.pumpWidget(_montar(m));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_valor(tester), greaterThan(v));
  });

  testWidgets('con reducir movimiento sale el dibujo y Mover lo mueve', (
    tester,
  ) async {
    pantalla(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(_montar(Montaje()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('quieto'), findsOneWidget);
    expect(_lottie, findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.text('Mover'), findsOneWidget);
    await tester.tap(_boton);
    await tester.pump();
    expect(_lottie, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(_valor(tester), closeTo(0.25, 0.02));
  });

  final buena = animacionPrueba;
  final rotas = {
    'vacío': '',
    'texto': 'esto no es json',
    'objeto vacío': '{}',
    'lista': '[]',
    'cortado': buena.substring(0, buena.length - 3),
    'sin capas': buena.replaceFirst(
      RegExp(r'"layers":\[.*\]\}$'),
      '"layers":[]}',
    ),
    'capa vacía': buena.replaceFirst(
      RegExp(r'"layers":\[.*\]\}$'),
      '"layers":[{"ty":4}]}',
    ),
  };
  for (final e in rotas.entries) {
    testWidgets('rota (${e.key}): sale el dibujo, sin botón ni excepción', (
      tester,
    ) async {
      pantalla(tester);
      await tester.pumpWidget(_montar(Montaje(), json: e.value));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('quieto'), findsOneWidget);
      expect(_lottie, findsNothing);
      expect(_boton, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
