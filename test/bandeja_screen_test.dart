import 'package:conocimiento_app_mobile/models/premio.dart';
import 'package:conocimiento_app_mobile/models/reto.dart';
import 'package:conocimiento_app_mobile/screens/bandeja_screen.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/theme/papel.dart';
import 'package:conocimiento_app_mobile/widgets/con_mas.dart';
import 'package:conocimiento_app_mobile/widgets/tarjeta_reto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

Finder clave(String k) => find.byKey(ValueKey(k));

List<Reto> retos(int n, {DateTime? leidaEl}) => [
  for (var i = 1; i <= n; i++)
    Reto(
      id: i,
      enunciado: 'Pregunta $i',
      opciones: const ['Bosteza', 'Alumbra', 'Se apaga sola'],
      pildoraTitulo: 'Farolas',
      leidaEl: leidaEl,
    ),
];

/// Abre la bandeja por encima de un botón, como se llega a ella.
Future<Montaje> abrir(
  WidgetTester tester, {
  List<Reto>? dados,
  void Function(Montaje m)? antes,
}) async {
  final m = Montaje();
  m.api.bandejaDada = Bandeja(retos: dados ?? retos(2));
  antes?.call(m);
  await tester.pumpWidget(
    m.app(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => abrirBandeja(context),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await asentar(tester);
  return m;
}

/// Marca una opción por su texto y comprueba.
Future<void> contestar(WidgetTester tester, String opcion) async {
  await tester.ensureVisible(find.text(opcion));
  await tester.tap(find.text(opcion));
  await tester.pump();
  await tester.ensureVisible(clave('reto_comprobar'));
  await tester.tap(clave('reto_comprobar'));
  await asentar(tester);
}

Future<void> continuar(WidgetTester tester) async {
  await tester.ensureVisible(clave('reto_continuar'));
  await tester.tap(clave('reto_continuar'));
  await asentar(tester);
}

String? estadoNori(WidgetTester tester) =>
    tester.widget<MascotaAnimadaViva>(find.byType(MascotaAnimadaViva)).estado;

/// Comprueba sin tocar el scroll: lo que se vea después lo ha puesto la app.
Future<void> contestarSinMover(WidgetTester tester, String opcion) async {
  await tester.tap(find.text(opcion));
  await tester.pump();
  await tester.tap(clave('reto_comprobar'));
  await asentar(tester);
}

RespuestaReto conExplicacion(int palabras) => RespuestaReto(
  acierto: true,
  correcta: 1,
  explicacion: List.generate(palabras, (i) => 'palabra${i % 7}').join(' '),
  premio: const Premio(monedas: 5),
  vuelveEnDias: 3,
);

void main() {
  setUpAll(cargarLiterata);

  group('la corrección a la vista', () {
    for (final letra in [1.0, 1.3]) {
      testWidgets('360 × 740, ×$letra, 45 palabras: se ve el principio', (
        tester,
      ) async {
        pantalla(tester, tamano: const Size(360, 740), letra: letra);
        await abrir(
          tester,
          antes: (m) => m.api.respuestaDada = conExplicacion(45),
        );
        await contestarSinMover(tester, 'Alumbra');
        final r = tester.getRect(find.text('Eso es'));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.bottom, lessThanOrEqualTo(740));
      });
    }

    testWidgets('con «reducir movimiento», igual', (tester) async {
      pantalla(tester, tamano: const Size(360, 740), letra: 1.3);
      final m = Montaje();
      m.api.bandejaDada = Bandeja(retos: retos(2));
      m.api.respuestaDada = conExplicacion(45);
      await tester.pumpWidget(
        m.app(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: TextButton(
                onPressed: () => abrirBandeja(context),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await asentar(tester);
      await contestarSinMover(tester, 'Alumbra');
      final r = tester.getRect(find.text('Eso es'));
      expect(r.top, greaterThanOrEqualTo(0));
      expect(r.bottom, lessThanOrEqualTo(740));
    });

    testWidgets('corta y ×1: también el botón', (tester) async {
      pantalla(tester, tamano: const Size(360, 740));
      await abrir(
        tester,
        antes: (m) => m.api.respuestaDada = conExplicacion(8),
      );
      await contestarSinMover(tester, 'Alumbra');
      expect(tester.getRect(find.text('Eso es')).top, greaterThanOrEqualTo(0));
      expect(
        tester.getRect(clave('reto_continuar')).bottom,
        lessThanOrEqualTo(740),
      );
    });

    testWidgets('ya contestado y el fallo de red, a la vista', (tester) async {
      pantalla(tester, tamano: const Size(360, 740), letra: 1.3);
      final m = await abrir(
        tester,
        antes: (m) =>
            m.api.errores['responder'] = errorApi(MotivoError.retoNoPendiente),
      );
      await contestarSinMover(tester, 'Alumbra');
      var r = tester.getRect(find.textContaining('ya lo tenías contestado'));
      expect(r.bottom, lessThanOrEqualTo(740));
      expect(r.top, greaterThanOrEqualTo(0));
      await tester.tap(clave('reto_continuar'));
      await asentar(tester);
      m.api.errores['responder'] = sinRed;
      await contestarSinMover(tester, 'Alumbra');
      r = tester.getRect(find.textContaining('Sin conexión'));
      expect(r.bottom, lessThanOrEqualTo(740));
      expect(r.top, greaterThanOrEqualTo(0));
    });
  });

  testWidgets('contestando va en papel; el resumen, no', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    await abrir(tester, dados: retos(1));
    expect(find.byType(HojaPapel), findsOneWidget);
    await contestar(tester, 'Alumbra');
    await continuar(tester);
    expect(clave('bandeja_resumen'), findsOneWidget);
    expect(find.byType(HojaPapel), findsNothing);
  });

  testWidgets('a 360 × 740 con letra ×2 sale «Hay más»', (tester) async {
    pantalla(tester, tamano: const Size(360, 740), letra: 2);
    await abrir(tester, antes: (m) => m.api.respuestaDada = conExplicacion(45));
    await contestarSinMover(tester, 'Alumbra');
    expect(find.byKey(ConMas.claveBoton), findsOneWidget);
  });

  testWidgets('el origen va en Literata, a 15 o más', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    await abrir(tester, dados: retos(1, leidaEl: DateTime(2026, 11, 17)));
    final e = tester.widget<Text>(find.textContaining('De «Farolas»')).style!;
    expect(e.fontFamily, 'Literata');
    expect(e.fontSize, greaterThanOrEqualTo(15));
  });

  testWidgets('dos retos: se contestan y el resumen suma lo ganado', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = await abrir(tester);
    expect(find.text('Tus retos'), findsOneWidget);
    expect(find.text('Reto 1 de 2'), findsOneWidget);
    expect(find.text('Siguiente reto'), findsNothing);
    await contestar(tester, 'Alumbra');
    expect(find.text('Siguiente reto'), findsOneWidget);
    await continuar(tester);
    expect(find.text('Reto 2 de 2'), findsOneWidget);
    expect(clave('reto_comprobar'), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(clave('reto_comprobar')).onPressed,
      isNull,
    );
    await contestar(tester, 'Bosteza');
    expect(find.text('Ver cómo ha ido'), findsOneWidget);
    await continuar(tester);
    expect(clave('bandeja_resumen'), findsOneWidget);
    expect(find.textContaining('1 de 2.'), findsOneWidget);
    expect(find.textContaining('+10'), findsWidgets);
    expect(m.api.respuestas, hasLength(2));
    expect(m.api.respuestas.map((r) => r.clave).toSet(), hasLength(2));
    expect(clave('bandeja_seguir'), findsNothing);
    expect(estadoNori(tester), 'exultante');
    await tester.tap(clave('bandeja_listo'));
    await asentar(tester);
    expect(find.text('abrir'), findsOneWidget);
  });

  RespuestaReto conLogro(String codigo) => RespuestaReto(
    acierto: true,
    correcta: 1,
    premio: Premio(monedas: 5, logros: [codigo]),
  );

  testWidgets('los logros de los retos se celebran juntos en el resumen', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = await abrir(
      tester,
      antes: (m) =>
          m.api.respuestasEnOrden.addAll([conLogro('L1'), conLogro('L2')]),
    );
    await contestar(tester, 'Alumbra');
    expect(m.celebrados, isEmpty);
    await continuar(tester);
    await contestar(tester, 'Alumbra');
    expect(m.celebrados, isEmpty);
    await continuar(tester);
    expect(clave('bandeja_resumen'), findsOneWidget);
    expect(m.celebrados, ['L1', 'L2']);
  });

  testWidgets('salir tras el primero celebra solo ese', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = await abrir(
      tester,
      antes: (m) =>
          m.api.respuestasEnOrden.addAll([conLogro('L1'), conLogro('L2')]),
    );
    await contestar(tester, 'Alumbra');
    expect(m.celebrados, isEmpty);
    await tester.tap(find.byType(BackButton));
    await asentar(tester);
    expect(find.text('abrir'), findsOneWidget);
    expect(m.celebrados, ['L1']);
  });

  testWidgets('de dónde sale: ayer y hace 3 días', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    // El reloj de Montaje es el 18 de noviembre a las 9 (UTC).
    final ayer = DateTime(2026, 11, 17);
    await abrir(tester, dados: retos(1, leidaEl: ayer));
    expect(find.textContaining('De «Farolas» · leída ayer'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await abrir(tester, dados: retos(1, leidaEl: DateTime(2026, 11, 15)));
    expect(
      find.textContaining('De «Farolas» · leída hace 3 días'),
      findsOneWidget,
    );
  });

  testWidgets('todo acertado: el pleno', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    await abrir(tester);
    for (var i = 0; i < 2; i++) {
      await contestar(tester, 'Alumbra');
      await continuar(tester);
    }
    expect(find.textContaining('Pleno'), findsOneWidget);
    expect(estadoNori(tester), 'exultante');
  });

  testWidgets('todo fallado: sin estado triste', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    await abrir(tester, dados: retos(3));
    for (var i = 0; i < 3; i++) {
      await contestar(tester, 'Bosteza');
      await continuar(tester);
    }
    expect(find.textContaining('0 de 3.'), findsOneWidget);
    expect(estadoNori(tester), 'feliz');
  });

  testWidgets('un reto ya contestado se sigue y no cuenta', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = await abrir(
      tester,
      antes: (m) =>
          m.api.errores['responder'] = errorApi(MotivoError.retoNoPendiente),
    );
    await contestar(tester, 'Alumbra');
    m.api.errores.clear();
    await continuar(tester);
    await contestar(tester, 'Alumbra');
    await continuar(tester);
    expect(find.textContaining('Pleno'), findsOneWidget);
    expect(clave('bandeja_resumen'), findsOneWidget);
  });

  testWidgets('si ninguno cuenta, sale la bandeja vacía', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    await abrir(
      tester,
      dados: retos(1),
      antes: (m) =>
          m.api.errores['responder'] = errorApi(MotivoError.retoNoPendiente),
    );
    await contestar(tester, 'Alumbra');
    await continuar(tester);
    expect(find.text('Bandeja limpia'), findsOneWidget);
  });

  testWidgets('ocho retos y quedan más: se vuelve a pedir', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = await abrir(
      tester,
      dados: retos(8),
      antes: (m) => m.api.respuestaDada = const RespuestaReto(
        acierto: true,
        correcta: 1,
        premio: Premio(monedas: 2),
        pendientes: 2,
      ),
    );
    for (var i = 1; i <= 8; i++) {
      expect(find.text('Reto $i de 8'), findsOneWidget);
      await contestar(tester, 'Alumbra');
      await continuar(tester);
    }
    expect(m.api.respuestas, hasLength(8));
    await tester.ensureVisible(clave('bandeja_seguir'));
    expect(clave('bandeja_seguir'), findsOneWidget);
    m.api.bandejaDada = Bandeja(retos: retos(2));
    await tester.tap(clave('bandeja_seguir'));
    await asentar(tester);
    expect(m.api.llamadas.where((c) => c == 'bandeja'), hasLength(2));
    expect(find.text('Reto 1 de 2'), findsOneWidget);
  });

  testWidgets('vacía', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    await abrir(tester, dados: const []);
    expect(find.text('Bandeja limpia'), findsOneWidget);
    expect(find.byType(TarjetaReto), findsNothing);
  });

  testWidgets('sin red: lo dice, sin preguntas, y Reintentar lo arregla', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = await abrir(
      tester,
      antes: (m) => m.api.errores['bandeja'] = sinRed,
    );
    expect(find.text('Sin conexión no hay retos'), findsOneWidget);
    expect(find.byType(TarjetaReto), findsNothing);
    m.api.errores.clear();
    await tester.tap(find.text('Reintentar'));
    await asentar(tester);
    expect(find.text('Reto 1 de 2'), findsOneWidget);
    expect(find.byType(TarjetaReto), findsOneWidget);
  });

  for (final codigo in identidadesPrueba) {
    for (final letra in [1.0, 1.3, 2.0]) {
      testWidgets('$codigo, letra ×$letra, a 320, sin desbordes', (
        tester,
      ) async {
        pantalla(tester, identidad: codigo, letra: letra);
        await abrir(tester, dados: retos(2, leidaEl: DateTime(2026, 11, 1)));
        await contestar(tester, 'Alumbra');
        await continuar(tester);
        await contestar(tester, 'Bosteza');
        await continuar(tester);
        expect(clave('bandeja_resumen'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
