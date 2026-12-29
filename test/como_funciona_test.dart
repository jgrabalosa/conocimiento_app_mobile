import 'package:conocimiento_app_mobile/screens/como_funciona_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/services/escribir_a_norday.dart';

import 'montaje.dart';

Future<void> _abrir(WidgetTester tester, {bool conRetos = true}) async {
  final m = Montaje();
  m.servicios.retosActivos = conRetos;
  await tester.pumpWidget(m.app(const ComoFuncionaScreen()));
  await asentar(tester);
}

void main() {
  tearDown(reiniciarEscribirANordayParaTest);

  testWidgets('con retos están los ocho títulos y ninguno abierto', (
    tester,
  ) async {
    await _abrir(tester);
    final t = await textos();

    for (final a in ApartadoComoFunciona.values) {
      expect(find.text(a.titulo(t)), findsOneWidget, reason: a.name);
      expect(find.text(a.cuerpo(t)), findsNothing, reason: a.name);
    }
    expect(ApartadoComoFunciona.values, hasLength(8));
  });

  testWidgets('sin retos no se habla de ellos', (tester) async {
    await _abrir(tester, conRetos: false);
    final t = await textos();
    final visibles = ApartadoComoFunciona.visibles(conRetos: false);
    expect(visibles, hasLength(6));
    expect(find.text(t.comoFuncionaRetosTitulo), findsNothing);
    expect(find.text(t.comoFuncionaFrenoTitulo), findsNothing);
    for (final a in visibles) {
      expect(find.text(a.titulo(t)), findsOneWidget, reason: a.name);
      final cuerpo = a.cuerpo(t).toLowerCase();
      for (final palabra in ['reto', 'ruta', 'rama', 'nivel', 'explorar']) {
        expect(cuerpo, isNot(contains(palabra)), reason: '${a.name}: $palabra');
      }
    }
  });

  testWidgets('abrir uno enseña su cuerpo y cierra el anterior', (
    tester,
  ) async {
    await _abrir(tester);
    final t = await textos();

    await tester.tap(find.text(ApartadoComoFunciona.retos.titulo(t)));
    await asentar(tester);
    expect(find.text(ApartadoComoFunciona.retos.cuerpo(t)), findsOneWidget);

    await tester.tap(find.text(ApartadoComoFunciona.freno.titulo(t)));
    await asentar(tester);
    expect(find.text(ApartadoComoFunciona.freno.cuerpo(t)), findsOneWidget);
    expect(find.text(ApartadoComoFunciona.retos.cuerpo(t)), findsNothing);

    await tester.tap(find.text(ApartadoComoFunciona.freno.titulo(t)));
    await asentar(tester);
    expect(find.text(ApartadoComoFunciona.freno.cuerpo(t)), findsNothing);
  });

  Future<void> abrirEscribenos(WidgetTester tester) async {
    pantalla(tester, tamano: const Size(400, 1000));
    await _abrir(tester);
    final t = await textos();
    await tester.tap(find.text(ApartadoComoFunciona.escribenos.titulo(t)));
    await asentar(tester);
  }

  testWidgets('«Escribir a Norday» lanza un mailto a esa dirección', (
    tester,
  ) async {
    final lanzados = <Uri>[];
    infoAppCorreo = () async => (app: 'App', version: '1.0+1');
    sistemaCorreo = () => 'sistema';
    lanzarCorreo = (uri) async {
      lanzados.add(uri);
      return true;
    };
    await abrirEscribenos(tester);

    await tester.tap(find.byKey(const ValueKey('como_funciona_escribir')));
    await asentar(tester);

    expect(lanzados, hasLength(1));
    expect(lanzados.single.scheme, 'mailto');
    expect(lanzados.single.path, 'hola@norday.app');
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('sin app de correo, avisa', (tester) async {
    infoAppCorreo = () async => (app: 'App', version: '1.0+1');
    sistemaCorreo = () => 'sistema';
    lanzarCorreo = (uri) async => false;
    await abrirEscribenos(tester);
    final t = await textos();

    await tester.tap(find.byKey(const ValueKey('como_funciona_escribir')));
    await asentar(tester);

    expect(find.text(t.correoNoHayApp), findsOneWidget);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('con todo abierto en $identidad, letra ×$letra, a 320', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: letra);
        await _abrir(tester);
        final t = await textos();

        for (final a in ApartadoComoFunciona.values) {
          // La lista no monta lo que queda lejos: primero se baja hasta él.
          await tester.scrollUntilVisible(find.text(a.titulo(t)), 200);
          await tester.ensureVisible(find.text(a.titulo(t)));
          await asentar(tester);
          await tester.tap(find.text(a.titulo(t)));
          await asentar(tester);
          expect(find.text(a.cuerpo(t)), findsOneWidget, reason: a.name);
          expect(tester.takeException(), isNull, reason: a.name);
        }
      });
    }
  }
}
