import 'package:conocimiento_app_mobile/services/reproductor_audio.dart';
import 'package:conocimiento_app_mobile/widgets/barra_escuchar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

Finder clave(String k) => find.byKey(ValueKey(k));

const _url = 'https://ejemplo.test/audio.mp3';

Future<Montaje> montar(
  WidgetTester tester, {
  int? segundos = 185,
  VoidCallback? alTerminar,
  VoidCallback? alCerrar,
}) async {
  final m = Montaje();
  await tester.pumpWidget(
    m.pestana(
      Align(
        alignment: Alignment.bottomCenter,
        child: BarraEscuchar(
          url: _url,
          segundos: segundos,
          alTerminar: alTerminar ?? () {},
          alCerrar: alCerrar ?? () {},
        ),
      ),
    ),
  );
  await asentar(tester);
  return m;
}

void main() {
  testWidgets('al aparecer pide reproducir la url', (tester) async {
    pantalla(tester);
    final m = await montar(tester);
    expect(m.reproductores.single.llamadas, ['reproducir $_url']);
  });

  testWidgets('el reloj sale de los segundos y luego del audio', (
    tester,
  ) async {
    pantalla(tester);
    final m = await montar(tester);
    expect(find.text('0:00 / 3:05'), findsOneWidget);
    m.reproductores.single.poner(
      m.reproductores.single.estado.value.copia(
        duracion: const Duration(seconds: 120),
        posicion: const Duration(seconds: 65),
      ),
    );
    await tester.pump();
    expect(find.text('1:05 / 2:00'), findsOneWidget);
  });

  testWidgets('pausar y seguir', (tester) async {
    pantalla(tester);
    final m = await montar(tester);
    await tester.tap(clave('escuchar_reproducir'));
    await tester.pump();
    await tester.tap(clave('escuchar_reproducir'));
    await tester.pump();
    expect(m.reproductores.single.llamadas, [
      'reproducir $_url',
      'pausar',
      'reproducir $_url',
    ]);
  });

  testWidgets('la velocidad da la vuelta: 1, 1,25, 1,5, 2 y 1', (tester) async {
    pantalla(tester);
    final m = await montar(tester);
    expect(find.text('1×'), findsOneWidget);
    for (final v in ['1,25×', '1,5×', '2×', '1×']) {
      await tester.tap(clave('escuchar_velocidad'));
      await tester.pump();
      expect(find.text(v), findsOneWidget);
    }
    expect(m.reproductores.single.llamadas.skip(1), [
      'velocidad 1.25',
      'velocidad 1.5',
      'velocidad 2.0',
      'velocidad 1.0',
    ]);
  });

  testWidgets('arrastrar la barra manda un solo salto, al soltar', (
    tester,
  ) async {
    pantalla(tester);
    final m = await montar(tester);
    final gesto = await tester.startGesture(
      tester.getCenter(clave('escuchar_barra')),
    );
    for (var i = 0; i < 10; i++) {
      await gesto.moveBy(const Offset(4, 0));
      await tester.pump();
    }
    expect(
      m.reproductores.single.llamadas.where((l) => l.startsWith('saltarA')),
      isEmpty,
    );
    await gesto.up();
    await tester.pump();
    expect(
      m.reproductores.single.llamadas.where((l) => l.startsWith('saltarA')),
      hasLength(1),
    );
  });

  testWidgets('en segundo plano se pausa y al volver no arranca solo', (
    tester,
  ) async {
    pantalla(tester);
    final m = await montar(tester);
    final r = m.reproductores.single;
    for (final e in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(e);
    }
    await tester.pump();
    expect(r.llamadas, ['reproducir $_url', 'pausar']);
    for (final e in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(e);
    }
    await tester.pump();
    expect(r.llamadas, ['reproducir $_url', 'pausar']);
    expect(r.estado.value.sonando, isFalse);
  });

  testWidgets('con fallo, lo dice', (tester) async {
    pantalla(tester);
    final m = await montar(tester);
    final l = await textos();
    m.reproductores.single.poner(const EstadoReproductor(fallo: true));
    await tester.pump();
    expect(find.text(l.escucharFallo), findsOneWidget);
  });

  testWidgets('al avisar el reproductor de que acabó, avisa la barra', (
    tester,
  ) async {
    pantalla(tester);
    var fin = 0;
    final m = await montar(tester, alTerminar: () => fin++);
    m.reproductores.single.acabar();
    expect(fin, 1);
  });

  testWidgets('al quitarla del árbol, cierra el reproductor', (tester) async {
    pantalla(tester);
    final m = await montar(tester);
    await tester.pumpWidget(m.pestana(const SizedBox()));
    expect(m.reproductores.single.llamadas.last, 'cerrar');
  });

  for (final identidad in identidadesPrueba) {
    testWidgets('$identidad, letra x2 a 320, sin desbordes', (tester) async {
      pantalla(tester, identidad: identidad, letra: 2);
      await montar(tester);
      expect(tester.takeException(), isNull);
      final rect = tester.getRect(find.byType(BarraEscuchar));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(320));
    });
  }
}
