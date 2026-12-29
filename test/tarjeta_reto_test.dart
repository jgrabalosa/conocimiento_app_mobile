import 'package:conocimiento_app_mobile/models/pregunta.dart';
import 'package:conocimiento_app_mobile/models/premio.dart';
import 'package:conocimiento_app_mobile/models/reto.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/theme/papel.dart';
import 'package:conocimiento_app_mobile/widgets/opcion_respuesta.dart';
import 'package:conocimiento_app_mobile/widgets/tarjeta_pregunta.dart';
import 'package:conocimiento_app_mobile/widgets/tarjeta_reto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

Finder clave(String k) => find.byKey(ValueKey(k));

/// Una explicación de [n] palabras inventadas.
String explicacionDe(int n) =>
    List.generate(n, (i) => 'palabra${i % 7}').join(' ');

RespuestaReto respuestaCon(
  String? explicacion, {
  bool acierto = true,
  bool tope = false,
}) => RespuestaReto(
  acierto: acierto,
  correcta: 1,
  explicacion: explicacion,
  premio: Premio(monedas: 5, topeAlcanzado: tope),
  vuelveEnDias: 3,
);

void main() {
  late Montaje m;
  late int continuado;
  late List<List<String>> ganados;
  setUpAll(cargarLiterata);

  /// [scroll]: dentro de un scroll (con [extra] de alto debajo) o sin él.
  Future<void> montar(
    WidgetTester tester, {
    VoidCallback? alDejarlo,
    bool scroll = true,
    bool reducir = false,
    double extra = 0,
    Reto? reto,
  }) async {
    continuado = 0;
    ganados = [];
    final tarjeta = TarjetaReto(
      reto: reto ?? retoPrueba(),
      textoContinuar: 'Listo',
      alContinuar: () => continuado++,
      alDejarlo: alDejarlo,
      alGanarLogros: ganados.add,
    );
    final Widget dentro = scroll
        ? SingleChildScrollView(
            child: Column(
              children: [
                tarjeta,
                if (extra > 0) SizedBox(height: extra),
              ],
            ),
          )
        : tarjeta;
    final cuerpo = reducir
        ? Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: dentro,
            ),
          )
        : dentro;
    await tester.pumpWidget(m.pestana(cuerpo));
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
    for (final letra in [1.0, 1.3, 2.0]) {
      testWidgets('$codigo, letra ×$letra, a 320', (tester) async {
        pantalla(tester, identidad: codigo, letra: letra);
        m.api.respuestaDada = respuestaCon(
          explicacionDe(45),
          acierto: false,
          tope: true,
        );
        await montar(tester, alDejarlo: () {});
        await tocar(tester, 'reto_opcion_0');
        await tocar(tester, 'reto_comprobar');
        expect(tester.takeException(), isNull);
      });

      testWidgets('$codigo, letra ×$letra, a 320: la pregunta', (tester) async {
        pantalla(tester, identidad: codigo, letra: letra);
        final p = PreguntaPildora.de(
          '¿Qué crees que pasa?\n- Una cosa | Autora Ficticia\n- Otra cosa',
        )!;
        await tester.pumpWidget(
          m.pestana(
            HojaPapel(
              papel: papelAJuego(),
              child: SingleChildScrollView(
                child: TarjetaPregunta(
                  pregunta: p,
                  elegida: 0,
                  rama: Colors.teal,
                  alElegir: (_) {},
                ),
              ),
            ),
          ),
        );
        await asentar(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }

  // ── La corrección se ve sola ─────────────────────────────────────────────

  group('la corrección a la vista', () {
    const alto = 740.0;
    Future<void> comprobar(WidgetTester tester) async {
      await tester.tap(clave('reto_opcion_1'));
      await tester.pump();
      await tester.tap(clave('reto_comprobar'));
      await asentar(tester);
    }

    double pixeles(WidgetTester tester) => tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;

    for (final letra in [1.0, 1.3]) {
      testWidgets('explicación de 45 palabras, ×$letra: se ve el principio', (
        tester,
      ) async {
        pantalla(tester, tamano: const Size(360, alto), letra: letra);
        m.api.respuestaDada = respuestaCon(explicacionDe(45));
        await montar(tester);
        await comprobar(tester);
        final r = tester.getRect(find.text('Eso es'));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.bottom, lessThanOrEqualTo(alto));
      });
    }

    testWidgets('con ×1.3 el principio de la corrección queda arriba', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(360, alto), letra: 1.3);
      m.api.respuestaDada = respuestaCon(explicacionDe(45));
      await montar(tester);
      await comprobar(tester);
      expect(tester.getRect(find.text('Eso es')).top, lessThan(100));
    });

    testWidgets('explicación corta, ×1: se ven la corrección y el botón', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(360, alto));
      m.api.respuestaDada = respuestaCon(explicacionDe(8));
      await montar(tester);
      await comprobar(tester);
      expect(tester.getRect(find.text('Eso es')).top, greaterThanOrEqualTo(0));
      expect(
        tester.getRect(clave('reto_continuar')).bottom,
        lessThanOrEqualTo(alto),
      );
    });

    testWidgets('con «reducir movimiento» llega de golpe', (tester) async {
      pantalla(tester, tamano: const Size(360, alto), letra: 1.3);
      m.api.respuestaDada = respuestaCon(explicacionDe(45));
      await montar(tester, reducir: true);
      await tester.tap(clave('reto_opcion_1'));
      await tester.pump();
      await tester.tap(clave('reto_comprobar'));
      for (var i = 0; i < 50 && find.text('Eso es').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));
      final enseguida = pixeles(tester);
      expect(enseguida, greaterThan(0));
      await asentar(tester);
      expect(pixeles(tester), enseguida);
      final r = tester.getRect(find.text('Eso es'));
      expect(r.top, inInclusiveRange(0, alto));
    });

    testWidgets('si ya se veía todo, no se mueve', (tester) async {
      pantalla(tester, tamano: const Size(390, 1000));
      m.api.respuestaDada = respuestaCon(explicacionDe(8));
      await montar(tester, extra: 1500);
      await comprobar(tester);
      expect(find.text('Eso es'), findsOneWidget);
      expect(pixeles(tester), 0);
    });

    testWidgets('sin Scrollable no falla', (tester) async {
      pantalla(tester, tamano: const Size(390, 2000));
      m.api.respuestaDada = respuestaCon(explicacionDe(45));
      await montar(tester, scroll: false);
      expect(find.byType(Scrollable), findsNothing);
      await comprobar(tester);
      expect(find.text('Eso es'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('«ya contestado» se ve sin tocar nada', (tester) async {
      pantalla(tester, tamano: const Size(360, alto), letra: 1.3);
      m.api.errores['responder'] = errorApi(MotivoError.retoNoPendiente);
      await montar(tester);
      await comprobar(tester);
      final r = tester.getRect(find.textContaining('ya lo tenías contestado'));
      expect(r.top, greaterThanOrEqualTo(0));
      expect(r.bottom, lessThanOrEqualTo(alto));
    });

    testWidgets('el fallo de red se ve sin tocar nada', (tester) async {
      pantalla(tester, tamano: const Size(360, alto), letra: 1.3);
      m.api.errores['responder'] = sinRed;
      await montar(tester);
      await comprobar(tester);
      final r = tester.getRect(find.textContaining('Sin conexión'));
      expect(r.top, greaterThanOrEqualTo(0));
      expect(r.bottom, lessThanOrEqualTo(alto));
    });
  });

  // ── La letra y las cajas ─────────────────────────────────────────────────

  group('la letra', () {
    Future<void> contestarFallando(WidgetTester tester) async {
      await tester.tap(clave('reto_opcion_0'));
      await tester.pump();
      await tester.tap(clave('reto_comprobar'));
      await asentar(tester);
    }

    TextStyle estilo(WidgetTester tester, Finder f) =>
        tester.widget<Text>(f).style!;

    for (final codigo in identidadesPrueba) {
      testWidgets('$codigo: nada menor de 15 y Literata al leer', (
        tester,
      ) async {
        pantalla(tester, identidad: codigo, tamano: const Size(360, 2000));
        final reto = retoPrueba();
        m.api.respuestaDada = respuestaCon(
          'Una explicación inventada.',
          acierto: false,
          tope: true,
        );
        await montar(tester);
        await contestarFallando(tester);
        final lee = <Finder>[
          find.text(reto.enunciado),
          for (final o in reto.opciones) find.text(o),
          find.text('Correcta'),
          find.text('Tu respuesta'),
          find.text('Una explicación inventada.'),
          find.text('Vuelve en 3 días'),
          find.textContaining('Por hoy no me caben'),
        ];
        for (final f in lee) {
          expect(f, findsOneWidget);
          final e = estilo(tester, f);
          expect(e.fontSize, greaterThanOrEqualTo(15), reason: '$f');
          expect(e.fontFamily ?? '', isNot(contains('Caveat')), reason: '$f');
        }
        for (final f in lee.skip(1)) {
          expect(estilo(tester, f).fontFamily, 'Literata', reason: '$f');
        }
        expect(
          estilo(tester, find.text('Una explicación inventada.')).height,
          1.5,
        );
      });
    }

    testWidgets('elegir una opción no cambia el alto de ninguna caja', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(320, 2000), letra: 1.3);
      await montar(
        tester,
        reto: Reto(
          id: 9,
          enunciado: 'Un enunciado cualquiera',
          opciones: [
            for (var i = 0; i < 3; i++)
              'Una opción larga, con bastantes palabras para que ocupe '
                  'varias líneas en una pantalla estrecha número $i',
          ],
        ),
      );
      double alto(int i) => tester.getSize(clave('reto_opcion_$i')).height;
      final antes = [for (var i = 0; i < 3; i++) alto(i)];
      for (var i = 0; i < 3; i++) {
        await tester.tap(clave('reto_opcion_$i'));
        await tester.pump();
        expect([for (var j = 0; j < 3; j++) alto(j)], antes, reason: '$i');
      }
    });

    testWidgets('la elegida va en negrita de Literata', (tester) async {
      pantalla(tester, tamano: const Size(360, 2000));
      await montar(tester);
      await tester.tap(clave('reto_opcion_0'));
      await tester.pump();
      expect(estilo(tester, find.text('Bosteza')).fontWeight, FontWeight.w700);
      expect(estilo(tester, find.text('Alumbra')).fontWeight, FontWeight.w400);
    });

    for (final codigo in identidadesPrueba) {
      testWidgets('$codigo: «Comprobar» sin elegir se lee (4,5:1)', (
        tester,
      ) async {
        pantalla(tester, identidad: codigo);
        await montar(tester);
        final boton = tester.widget<ElevatedButton>(clave('reto_comprobar'));
        expect(boton.onPressed, isNull);
        const apagado = {WidgetState.disabled};
        final fondo = boton.style!.backgroundColor!.resolve(apagado)!;
        final rotulo = boton.style!.foregroundColor!.resolve(apagado)!;
        expect(fondo.a, 1);
        expect(contraste(rotulo, fondo), greaterThanOrEqualTo(4.5));
      });
    }

    testWidgets('el antetítulo de la pregunta, a 7:1 sobre el papel', (
      tester,
    ) async {
      pantalla(tester, identidad: 'TEMA_DULCE');
      final papel = papelAJuego();
      final p = PreguntaPildora.de('¿Qué crees?\n- Una\n- Otra')!;
      await tester.pumpWidget(
        m.pestana(
          HojaPapel(
            papel: papel,
            child: SingleChildScrollView(
              child: TarjetaPregunta(
                pregunta: p,
                elegida: null,
                rama: const Color(0xFF8A8A00),
                alElegir: (_) {},
              ),
            ),
          ),
        ),
      );
      final e = estilo(tester, find.text('Antes de leer: ¿tú qué crees?'));
      expect(e.fontFamily, 'Literata');
      expect(e.fontSize, greaterThanOrEqualTo(15));
      expect(contraste(e.color!, papel.bg), greaterThanOrEqualTo(7));
      expect(contraste(e.color!, papel.surface), greaterThanOrEqualTo(7));
      final nota = estilo(tester, find.textContaining('nadie te pone nota'));
      expect(nota.fontFamily, 'Literata');
      expect(nota.fontSize, greaterThanOrEqualTo(15));
      expect(estilo(tester, find.text('Una')).fontFamily, 'Literata');
    });
  });
}
