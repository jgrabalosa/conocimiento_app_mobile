import 'dart:convert';

import 'package:conocimiento_app_mobile/models/biblioteca.dart';
import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/models/match.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/temas.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Match, la Biblioteca y «Tus temas» tal como los manda el servidor, y lo que
/// pasa si llega algo raro: nada tumba una pantalla.
void main() {
  group('TemasUsuario', () {
    test('lee los temas con sus subtemas', () {
      final t = TemasUsuario.fromJson({
        'nuevo': true,
        'retosActivos': false,
        'temas': [
          {
            'id': 5,
            'codigo': 'filosofia',
            'nombre': 'Filosofía',
            'descripcion': 'Preguntas.',
            'icono': null,
            'color': '#D9663F',
            'subtemas': [
              {'id': 7, 'titulo': 'Farolas', 'elegido': true, 'total': 12},
              {
                'id': 8,
                'titulo': 'Bancos',
                'elegido': false,
                'leidas': 2,
                'total': 6,
              },
            ],
          },
        ],
      });
      expect(t.nuevo, isTrue);
      expect(t.retosActivos, isFalse);
      expect(t.temas.single.nombre, 'Filosofía');
      expect(t.subtemas.map((s) => s.cuenta.titulo), ['Farolas', 'Bancos']);
      expect(t.subtemas.last.cuenta.leidas, 2);
      expect(t.apagados, {8});
    });

    test('lo que no se entiende se salta', () {
      final t = TemasUsuario.fromJson({
        'temas': [
          'x',
          {'nombre': 'Sin id'},
          {
            'id': 1,
            'subtemas': [
              {'titulo': 'sin id'},
            ],
          },
          {
            'id': 2,
            'subtemas': [
              {'id': 3},
            ],
          },
        ],
      });
      expect(t.temas.map((t) => t.id), [2]);
      expect(t.subtemas.single.elegido, isTrue);
      expect(TemasUsuario.fromJson('x').temas, isEmpty);
    });
  });

  group('LoteMatch', () {
    test('lee las tarjetas', () {
      final l = LoteMatch.fromJson({
        'pildoras': [
          {
            'pildora': {'id': 36, 'gancho': 'g', 'version': 2},
            'libro': 'El reloj sin prisa',
            'autor': ' ',
            'portadaSvg': '<svg/>',
            'subtema': {'id': 9, 'titulo': 'Mesas', 'leidas': 1, 'total': 6},
          },
          {'pildora': <String, Object>{}},
          'x',
        ],
        'fin': null,
        'porLeer': 2,
        'hayMas': true,
      });
      final t = l.tarjetas.single;
      expect(t.id, 36);
      expect(t.pildora.version, 2);
      expect(t.libro, 'El reloj sin prisa');
      expect(t.autor, isNull);
      expect(t.subtema?.total, 6);
      expect((l.fin, l.porLeer, l.hayMas), (null, 2, true));
    });

    test('cada fin, y uno que no se conoce', () {
      FinMatch? fin(Object? v) =>
          LoteMatch.fromJson({'pildoras': <Object>[], 'fin': v}).fin;
      expect(fin('CERRADAS'), FinMatch.cerradas);
      expect(fin('SUBTEMA'), FinMatch.subtema);
      expect(fin('POR_LEER'), FinMatch.porLeer);
      expect(fin('TODO_LEIDO'), FinMatch.todoLeido);
      expect(fin('SIN_PILDORAS'), FinMatch.sinPildoras);
      expect(fin('OTRO'), FinMatch.todoLeido);
      expect(fin(null), isNull);
    });
  });

  group('Biblioteca', () {
    final json = {
      'porLeer': [18, 99, 6],
      'temas': [
        {
          'id': 5,
          'codigo': 'filosofia',
          'nombre': 'Filosofía',
          'color': '#D9663F',
          'subtemas': [
            {
              'id': 7,
              'titulo': 'Farolas',
              'elegido': false,
              'retirado': true,
              'leidas': 1,
              'total': 12,
              'medallas': [
                {
                  'cuarto': 1,
                  'pildoras': 3,
                  'conseguida': true,
                  'logro': 'CONO_SUBTEMA_7_BRONCE',
                },
                {'cuarto': 9},
              ],
              'pildoras': [
                {'id': 5, 'estado': 'LEIDA', 'titulo': 'A', 'minutos': 4},
                {
                  'id': 6,
                  'estado': 'POR_LEER',
                  'titulo': 'B',
                  'guardada': true,
                  'version': 3,
                },
                {'id': 18, 'estado': 'POR_LEER', 'titulo': 'C'},
                {
                  'id': 7,
                  'estado': 'TAPADA',
                  'abierta': false,
                  'titulo': null,
                  'version': null,
                },
                {'estado': 'LEIDA'},
              ],
            },
          ],
        },
      ],
    };

    test('lee la colección, y lo por leer en su orden', () {
      final b = Biblioteca.fromJson(json);
      final s = b.temas.single.colecciones.single;
      expect(
        (s.elegido, s.retirado, s.tieneAlgo, s.cuenta.leidas),
        (false, true, true, 1),
      );
      expect(s.medallas.single.pildoras, 3);
      expect(s.medallas.single.logro, 'CONO_SUBTEMA_7_BRONCE');
      expect(s.celdas.map((c) => c.estado), [
        EstadoCelda.leida,
        EstadoCelda.porLeer,
        EstadoCelda.porLeer,
        EstadoCelda.tapada,
      ]);
      expect((s.celdas[1].guardada, s.celdas[1].version), (true, 3));
      expect((s.celdas.last.abierta, s.celdas.last.titulo), (false, ''));
      // El 99 no está en ninguna colección: se salta.
      expect(b.porLeerConTema.map((c) => c.celda.titulo), ['C', 'B']);
      expect(b.porLeerConTema.first.tema.nombre, 'Filosofía');
    });

    test('con algo raro, vacía', () {
      expect(Biblioteca.fromJson(null).temas, isEmpty);
      expect(
        Biblioteca.fromJson({
          'porLeer': 'x',
          'temas': [3],
        }).temas,
        isEmpty,
      );
    });
  });

  test('ResultadoLectura lee lo del subtema, y sin ello no falla', () {
    final r = ResultadoLectura.fromJson({
      'subtema': {'id': 7, 'titulo': 'Farolas', 'leidas': 3, 'total': 12},
      'medallas': [1, 7, 'x'],
      'logrosMedallas': ['CONO_SUBTEMA_7_BRONCE'],
      'hanSalido': true,
      'racha': {'dias': 3, 'hoyCuenta': true},
    });
    expect((r.subtema?.leidas, r.hanSalido), (3, true));
    expect(r.medallas, [1]);
    expect(r.logrosMedallas, ['CONO_SUBTEMA_7_BRONCE']);
    expect(r.racha?.dias, 3);
    final vacio = ResultadoLectura.fromJson({'subtema': null});
    expect((vacio.subtema, vacio.hanSalido, vacio.racha), (null, false, null));
    expect(vacio.medallas, isEmpty);
    expect(vacio.logrosMedallas, isEmpty);
  });

  test('PildoraResumen lee la versión; sin ella, 1', () {
    expect(PildoraResumen.fromJson({'id': 1, 'version': 4}).version, 4);
    expect(PildoraResumen.fromJson({'id': 1}).version, 1);
    expect(
      PildoraResumen.fromJson({
        'id': 1,
        'version': 4,
      }).copia(guardada: true).version,
      4,
    );
  });

  group('la API', () {
    late List<String> vistas;
    ApiConocimientoHttp api(Object? respuesta, [int estado = 200]) =>
        ApiConocimientoHttp(
          baseUrl: 'https://ejemplo.test/api',
          cabeceras: () async => {},
          cliente: MockClient((r) async {
            vistas.add('${r.method} ${r.url.path}?${r.url.query} ${r.body}');
            return http.Response(jsonEncode(respuesta), estado);
          }),
        );
    setUp(() => vistas = []);

    test('verbo, URL y cuerpo', () async {
      await api({}).temas();
      await api({}).guardarTemas({9, 2});
      await api({}).match();
      await api({}).match(subtemaId: 4, excluir: {1, 2});
      await api({}).biblioteca();
      await api(null, 204).deshacerDescarte(3);
      expect(vistas, [
        'GET /api/conocimiento/temas? ',
        'PUT /api/conocimiento/temas? {"apagados":[2,9]}',
        'GET /api/conocimiento/match? ',
        'GET /api/conocimiento/match?subtemaId=4&excluir=1%2C2 ',
        'GET /api/conocimiento/biblioteca? ',
        'DELETE /api/conocimiento/pildoras/3/descartar? ',
      ]);
    });

    test('apagarlos todos llega con su motivo', () async {
      await expectLater(
        api({
          'mensaje': 'Deja al menos un tema encendido.',
          'motivo': 'FALTA_UN_TEMA',
        }, 400).guardarTemas({1}),
        throwsA(
          isA<ErrorConocimiento>().having(
            (e) => e.motivo,
            'motivo',
            MotivoError.faltaUnTema,
          ),
        ),
      );
    });
  });
}
