import 'dart:ui';

import 'package:conocimiento_app_mobile/models/guion_dibujo.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/texto_tarjeta.dart';
import 'package:conocimiento_app_mobile/widgets/escena_propia.dart';
import 'package:conocimiento_app_mobile/widgets/pagina_por_pasos.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'los pasos salen de las marcas, en orden, y acaban un fotograma antes',
    () {
      final g = GuionDibujo.leer(animacionPorPasos())!;
      expect(
        [for (final p in g.pasos) (p.desde, p.hasta)],
        [(0, 14), (15, 29), (50, 59)],
      );
      expect(g.juego, isNull);
      expect(g.bucles, isEmpty);
    },
  );

  test('sin marcas, con un solo paso o sin entenderse, no va por pasos', () {
    expect(GuionDibujo.leer(animacionPrueba), isNull);
    expect(GuionDibujo.leer(animacionPorPasos(pasos: 1)), isNull);
    for (final malo in ['', '[]', '{}', '3', '{"markers":3}', 'nada']) {
      expect(GuionDibujo.leer(malo), isNull, reason: malo);
    }
    // Se cuenta hasta el primero que falte.
    const saltado =
        '{"markers":[{"cm":"paso-1","tm":0,"dr":5},{"cm":"paso-2","tm":5,"dr":5},'
        '{"cm":"paso-4","tm":10,"dr":5},{"cm":"x"},7]}';
    expect(GuionDibujo.leer(saltado)!.pasos, hasLength(2));
  });

  test('lo que se repite va detrás de su paso o de su tramo', () {
    const json =
        '{"markers":[{"cm":"paso-1","tm":0,"dr":5},{"cm":"paso-2","tm":5,"dr":5},'
        '{"cm":"bucle-paso-2","tm":10,"dr":8}]}';
    final g = GuionDibujo.leer(json)!;
    expect(g.bucles.keys.single, same(g.pasos[1]));
    expect(g.bucles[g.pasos[1]]!.desde, 10);
  });

  test('el juego: las zonas, con su tramo y su nombre', () {
    final j = GuionDibujo.leer(animacionPorPasos(juego: juegoZonas))!.juego!;
    expect(j.paso, 1);
    expect((j.dice, j.luego), ('Toca una farola.', 'Prueba la otra, o sigue.'));
    expect([for (final z in j.zonas) z.nombre], ['Una', 'Dos']);
    expect([for (final z in j.zonas) z.tramo.desde], [30, 40]);
    expect(j.zonas.last.caja, const Rect.fromLTRB(50, 70, 100, 100));
    expect(j.dedo, isNull);
  });

  test('el juego: el dedo, con lo que falte por defecto', () {
    final j = GuionDibujo.leer(animacionPorPasos(juego: juegoDedo))!.juego!;
    expect(j.paso, 0);
    expect((j.dedo!.x0, j.dedo!.x1, j.dedo!.y0), (10, 90, 50));
    expect((j.dedo!.en, j.dedo!.va), (0, 0.5));
    expect(j.zonas, isEmpty);
  });

  test('un juego mal escrito se queda fuera y el dibujo se cuenta igual', () {
    final zona = (juegoZonas['zonas']! as List).first as Map<String, Object?>;
    final malos = <String, Map<String, Object?>>{
      'sin nada que tocar': {...juegoZonas}..remove('zonas'),
      'con las dos cosas': {...juegoZonas, 'dedo': juegoDedo['dedo']},
      'paso 0': {...juegoZonas, 'paso': 0},
      'paso que no hay': {...juegoZonas, 'paso': 4},
      'sin decir qué hacer': {...juegoZonas, 'dice': ' '},
      'tramo que no hay': {
        ...juegoZonas,
        'zonas': [
          {...zona, 'tramo': 'tres'},
        ],
      },
      'zona sin medidas': {
        ...juegoZonas,
        'zonas': [
          {...zona}..remove('x1'),
        ],
      },
    };
    for (final MapEntry(:key, :value) in malos.entries) {
      final g = GuionDibujo.leer(animacionPorPasos(juego: value));
      expect(g!.pasos, hasLength(3), reason: key);
      expect(g.juego, isNull, reason: key);
    }
  });

  test('los párrafos de una tarjeta', () {
    expect(
      TextoTarjeta.leer('## T\n\nUno.\n \nDos\nseguido.\r\n\r\n').parrafos,
      ['Uno.', 'Dos\nseguido.'],
    );
    expect(TextoTarjeta.leer('## T').parrafos, isEmpty);
  });

  test('por pasos, solo si hay tantos párrafos como pasos', () {
    TarjetaPorPasos? de({
      int parrafos = 3,
      String? json,
      TipoTarjeta tipo = TipoTarjeta.contenido,
    }) => TarjetaPorPasos.de(
      Tarjeta(
        orden: 1,
        tipo: tipo,
        texto: '## T\n\n${List.filled(parrafos, 'Una frase.').join('\n\n')}',
        visualSvg: svgPrueba,
        visualAnimado: json ?? animacionPorPasos(),
      ),
      DibujosDePildora(const {}),
    );
    expect(de()!.pasos, 3);
    expect(de()!.titular, 'T');
    expect(de(parrafos: 2), isNull);
    expect(de(parrafos: 4), isNull);
    expect(de(json: animacionPrueba), isNull);
    expect(de(tipo: TipoTarjeta.noriApertura), isNull);
    // Las marcas se entienden y el dibujo no.
    const sinCapas =
        '{"v":"5","fr":30,"ip":0,"op":9,"w":9,"h":9,"layers":[],"markers":['
        '{"cm":"paso-1","tm":0,"dr":3},{"cm":"paso-2","tm":3,"dr":3},'
        '{"cm":"paso-3","tm":6,"dr":3}]}';
    expect(de(json: sinCapas), isNull);
  });
}
