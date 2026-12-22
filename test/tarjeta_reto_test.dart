import 'package:conocimiento_app_mobile/models/premio.dart';
import 'package:conocimiento_app_mobile/models/reto.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/widgets/opcion_respuesta.dart';
import 'package:conocimiento_app_mobile/widgets/tarjeta_reto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

Finder clave(String k) => find.byKey(ValueKey(k));

void main() {
  late Montaje m;
  late int continuado;
  late List<List<String>> ganados;
  Future<void> montar(WidgetTester tester, {VoidCallback? alDejarlo}) async {
    continuado = 0;
    ganados = [];
    await tester.pumpWidget(
      m.pestana(
        SingleChildScrollView(
          child: TarjetaReto(
            reto: retoPrueba(),
            textoContinuar: 'Listo',
            alContinuar: () => continuado++,
            alDejarlo: alDejarlo,
            alGanarLogros: ganados.add,
          ),
        ),
      ),
    );
    await asentar(tester);
  }

  EstadoOpcion estado(WidgetTester t, int i) =>
      t.widget<OpcionRespuesta>(clave('reto_opcion_$i')).estado;
  Future<void> tocar(WidgetTester tester, String k) async {
    await tester.ensureVisible(clave(k));
    await tester.tap(clave(k));
    await asentar(tester);
  }

  setUp(() => m = Montaje());

  testWidgets('baraja lo que se ve y envía el índice original, una vez', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    await montar(tester);
    double y(int i) => tester.getTopLeft(clave('reto_opcion_$i')).dy;
    expect(y(2), lessThan(y(1)));
    expect(y(1), lessThan(y(0)));
    await tester.tap(clave('reto_comprobar'));
    expect(m.api.respuestas, isEmpty);
    await tocar(tester, 'reto_opcion_1');
    expect(estado(tester, 1), EstadoOpcion.elegida);
    await tester.tap(clave('reto_comprobar'));
    await tester.tap(clave('reto_comprobar'), warnIfMissed: false);
    await asentar(tester);
    expect(m.api.respuestas, [(retoId: 9, clave: 'clave-1', opcion: 1)]);
    expect(find.text('Eso es'), findsOneWidget);
    expect(find.text('Vuelve en 3 días'), findsOneWidget);
    expect(
      [for (var i = 0; i < 3; i++) estado(tester, i)],
      [EstadoOpcion.apagada, EstadoOpcion.correcta, EstadoOpcion.apagada],
    );
    expect(m.servicios.cambios.value, 1);
    await tocar(tester, 'reto_continuar');
    expect(continuado, 1);
  });

  testWidgets('acertar vibra una vez, suave', (tester) async {
    pantalla(tester);
    final vibraciones = escucharVibracion(tester);
    await montar(tester);
    await tocar(tester, 'reto_opcion_1');
    expect(vibraciones, isEmpty);
    await tocar(tester, 'reto_comprobar');
    expect(vibraciones, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('fallar no vibra', (tester) async {
    pantalla(tester);
    final vibraciones = escucharVibracion(tester);
    m.api.respuestaDada = const RespuestaReto(
      acierto: false,
      correcta: 1,
      premio: Premio(monedas: 0),
    );
    await montar(tester);
    await tocar(tester, 'reto_opcion_0');
    await tocar(tester, 'reto_comprobar');
    expect(find.text('Correcta'), findsOneWidget);
    expect(vibraciones, isEmpty);
  });

  testWidgets('ya contestado no vibra', (tester) async {
    pantalla(tester);
    final vibraciones = escucharVibracion(tester);
    m.api.errores['responder'] = errorApi(MotivoError.retoNoPendiente);
    await montar(tester);
    await tocar(tester, 'reto_opcion_1');
    await tocar(tester, 'reto_comprobar');
    expect(find.textContaining('ya lo tenías contestado'), findsOneWidget);
    expect(vibraciones, isEmpty);
  });

  testWidgets('sin red no vibra', (tester) async {
    pantalla(tester);
    final vibraciones = escucharVibracion(tester);
    m.api.errores['responder'] = sinRed;
    await montar(tester);
    await tocar(tester, 'reto_opcion_1');
    await tocar(tester, 'reto_comprobar');
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    expect(vibraciones, isEmpty);
  });

  testWidgets('el fallo enseña la correcta y la suya', (tester) async {
    pantalla(tester);
    m.api.respuestaDada = const RespuestaReto(
      acierto: false,
      correcta: 1,
      premio: Premio(monedas: 2, logros: ['L1']),
    );
    await montar(tester);
    await tocar(tester, 'reto_opcion_0');
    await tocar(tester, 'reto_comprobar');
    expect(find.text('Casi. Justo por esto lo repasamos.'), findsOneWidget);
    expect(find.text('Correcta'), findsOneWidget);
    expect(find.text('Tu respuesta'), findsOneWidget);
    // El inmediato no vuelve: sin «Vuelve…».
    expect(find.textContaining('Vuelve'), findsNothing);
    expect(ganados, [
      ['L1'],
    ]);
    expect(m.celebrados, isEmpty);
  });

  testWidgets('sin red se reintenta con la misma clave y la misma opción', (
    tester,
  ) async {
    pantalla(tester);
    m.api.errores['responder'] = sinRed;
    await montar(tester, alDejarlo: () {});
    await tocar(tester, 'reto_opcion_1');
    await tocar(tester, 'reto_comprobar');
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    await tocar(tester, 'reto_opcion_0');
    expect(estado(tester, 1), EstadoOpcion.elegida);
    m.api.errores.clear();
    await tocar(tester, 'reto_reintentar');
    expect(m.api.respuestas.toSet(), hasLength(1));
    expect(m.api.respuestas, hasLength(2));
    expect(clave('reto_dejarlo'), findsNothing);
  });

  testWidgets('ya contestado en otro móvil: se dice y se sigue', (
    tester,
  ) async {
    pantalla(tester);
    m.api.errores['responder'] = errorApi(MotivoError.retoNoPendiente);
    await montar(tester);
    await tocar(tester, 'reto_opcion_1');
    await tocar(tester, 'reto_comprobar');
    expect(find.textContaining('ya lo tenías contestado'), findsOneWidget);
    await tocar(tester, 'reto_continuar');
    expect(continuado, 1);
  });

  for (final codigo in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('$codigo, letra ×$letra, a 320', (tester) async {
        pantalla(tester, identidad: codigo, letra: letra);
        await montar(tester, alDejarlo: () {});
        await tocar(tester, 'reto_opcion_0');
        await tocar(tester, 'reto_comprobar');
        expect(tester.takeException(), isNull);
      });
    }
  }
}
