import 'dart:convert';

import 'package:conocimiento_app_mobile/models/aviso.dart';
import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/models/preferencia_categoria.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

const _base = 'https://ejemplo.test/api/conocimiento';

const _resumen = {'id': 3, 'titulo': 'Por qué bostezan las farolas'};

/// Una petición recibida, para comprobarla.
class _Recibida {
  _Recibida(this.metodo, this.url, this.cuerpo);
  final String metodo;
  final String url;
  final String cuerpo;
}

({ApiConocimientoHttp api, List<_Recibida> vistas}) _montar(
  http.Response Function(http.Request) responde,
) {
  final vistas = <_Recibida>[];
  final cliente = MockClient((r) async {
    vistas.add(_Recibida(r.method, r.url.toString(), r.body));
    return responde(r);
  });
  final api = ApiConocimientoHttp(
    cliente: cliente,
    cabeceras: () async => {'Authorization': 'Bearer t'},
    baseUrl: 'https://ejemplo.test/api',
  );
  return (api: api, vistas: vistas);
}

http.Response _json(Object? cuerpo, [int estado = 200]) => http.Response(
  jsonEncode(cuerpo),
  estado,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

PeticionLectura _lectura() => PeticionLectura(
  clave: 'k-1',
  pildoraId: 3,
  leidaUtc: DateTime.utc(2026, 11, 18, 9),
);

void main() {
  group('verbo, URL y cuerpo de cada método', () {
    final casos =
        <
          ({
            String nombre,
            Future<Object?> Function(ApiConocimiento) llama,
            String metodo,
            String ruta,
            Object? cuerpo,
            Object? respuesta,
            int estado,
          })
        >[
          (
            nombre: 'categorias',
            llama: (a) => a.categorias(),
            metodo: 'GET',
            ruta: 'categorias',
            cuerpo: null,
            respuesta: <Object>[],
            estado: 200,
          ),
          (
            nombre: 'preferencias',
            llama: (a) => a.preferencias(),
            metodo: 'GET',
            ruta: 'preferencias',
            cuerpo: null,
            respuesta: <Object>[],
            estado: 200,
          ),
          (
            nombre: 'guardarPreferencias',
            llama: (a) => a.guardarPreferencias([
              PreferenciaCategoria(
                categoriaId: 1,
                nombre: 'Mente',
                estado: 'QUIERE',
              ),
            ]),
            metodo: 'PUT',
            ruta: 'preferencias',
            cuerpo: [
              {
                'categoriaId': 1,
                'nombre': 'Mente',
                'icono': null,
                'color': null,
                'estado': 'QUIERE',
              },
            ],
            respuesta: <Object>[],
            estado: 200,
          ),
          (
            nombre: 'hoy',
            llama: (a) => a.hoy(),
            metodo: 'GET',
            ruta: 'hoy',
            cuerpo: null,
            respuesta: {},
            estado: 200,
          ),
          (
            nombre: 'pildora',
            llama: (a) => a.pildora(3),
            metodo: 'GET',
            ruta: 'pildoras/3',
            cuerpo: null,
            respuesta: _resumen,
            estado: 200,
          ),
          (
            nombre: 'bandeja',
            llama: (a) => a.bandeja(),
            metodo: 'GET',
            ruta: 'bandeja',
            cuerpo: null,
            respuesta: {},
            estado: 200,
          ),
          (
            nombre: 'responder',
            llama: (a) => a.responder(9, clave: 'c-1', opcion: 1),
            metodo: 'POST',
            ruta: 'retos/9/respuestas',
            cuerpo: {'clave': 'c-1', 'opcion': 1},
            respuesta: {},
            estado: 201,
          ),
          (
            nombre: 'rutas sin rama',
            llama: (a) => a.rutas(),
            metodo: 'GET',
            ruta: 'rutas',
            cuerpo: null,
            respuesta: <Object>[],
            estado: 200,
          ),
          (
            nombre: 'rutas con rama',
            llama: (a) => a.rutas(ramaId: 1),
            metodo: 'GET',
            ruta: 'rutas?ramaId=1',
            cuerpo: null,
            respuesta: <Object>[],
            estado: 200,
          ),
          (
            nombre: 'ruta',
            llama: (a) => a.ruta(4),
            metodo: 'GET',
            ruta: 'rutas/4',
            cuerpo: null,
            respuesta: {'id': 4},
            estado: 200,
          ),
          (
            nombre: 'siguienteMatch',
            llama: (a) => a.siguienteMatch(),
            metodo: 'GET',
            ruta: 'pildoras/siguiente',
            cuerpo: null,
            respuesta: {'pildora': null, 'hayContenido': false},
            estado: 200,
          ),
          (
            nombre: 'ponerEnCola',
            llama: (a) => a.ponerEnCola(3),
            metodo: 'POST',
            ruta: 'pildoras/3/cola',
            cuerpo: null,
            respuesta: null,
            estado: 204,
          ),
          (
            nombre: 'quitarDeCola',
            llama: (a) => a.quitarDeCola(3),
            metodo: 'DELETE',
            ruta: 'pildoras/3/cola',
            cuerpo: null,
            respuesta: null,
            estado: 204,
          ),
          (
            nombre: 'cola',
            llama: (a) => a.cola(),
            metodo: 'GET',
            ruta: 'cola',
            cuerpo: null,
            respuesta: [_resumen],
            estado: 200,
          ),
          (
            nombre: 'descartar',
            llama: (a) => a.descartar(3),
            metodo: 'POST',
            ruta: 'pildoras/3/descartar',
            cuerpo: null,
            respuesta: null,
            estado: 204,
          ),
          (
            nombre: 'guardar',
            llama: (a) => a.guardar(3, true),
            metodo: 'PUT',
            ruta: 'pildoras/3/guardar',
            cuerpo: {'guardar': true},
            respuesta: null,
            estado: 204,
          ),
          (
            nombre: 'valorar con nota',
            llama: (a) => a.valorar(3, 4, nota: 'bien'),
            metodo: 'POST',
            ruta: 'pildoras/3/valoracion',
            cuerpo: {'puntuacion': 4, 'notaPersonal': 'bien'},
            respuesta: null,
            estado: 204,
          ),
          (
            nombre: 'valorar sin nota',
            llama: (a) => a.valorar(3, 4),
            metodo: 'POST',
            ruta: 'pildoras/3/valoracion',
            cuerpo: {'puntuacion': 4},
            respuesta: null,
            estado: 200,
          ),
          (
            nombre: 'coleccion sin filtros',
            llama: (a) => a.coleccion(),
            metodo: 'GET',
            ruta: 'pildoras/coleccion',
            cuerpo: null,
            respuesta: <Object>[],
            estado: 200,
          ),
          (
            nombre: 'coleccion con filtros',
            llama: (a) =>
                a.coleccion(categoriaId: 2, estado: EstadoColeccion.guardada),
            metodo: 'GET',
            ruta: 'pildoras/coleccion?categoriaId=2&estado=GUARDADA',
            cuerpo: null,
            respuesta: <Object>[],
            estado: 200,
          ),
          (
            nombre: 'aviso',
            llama: (a) => a.aviso(),
            metodo: 'GET',
            ruta: 'aviso',
            cuerpo: null,
            respuesta: {'activo': true, 'hora': '20:00'},
            estado: 200,
          ),
          (
            nombre: 'guardarAviso',
            llama: (a) =>
                a.guardarAviso(const AvisoDiario(activo: false, hora: '08:30')),
            metodo: 'PUT',
            ruta: 'aviso',
            cuerpo: {'activo': false, 'hora': '08:30'},
            respuesta: {'activo': false, 'hora': '08:30'},
            estado: 200,
          ),
        ];

    for (final c in casos) {
      test(c.nombre, () async {
        final m = _montar(
          (_) => c.respuesta == null
              ? http.Response('', c.estado)
              : _json(c.respuesta, c.estado),
        );
        await c.llama(m.api);
        final v = m.vistas.single;
        expect(v.metodo, c.metodo);
        expect(v.url, '$_base/${c.ruta}');
        if (c.cuerpo == null) {
          expect(v.cuerpo, isEmpty);
        } else {
          expect(jsonDecode(v.cuerpo), c.cuerpo);
        }
      });
    }
  });

  group('respuestas y errores', () {
    test('coleccion() sin filtros no lleva ?', () async {
      final m = _montar((_) => _json(<Object>[]));
      await m.api.coleccion();
      expect(m.vistas.single.url, isNot(contains('?')));
    });

    test('un 204 no se intenta leer', () async {
      final m = _montar((_) => http.Response('', 204));
      await m.api.ponerEnCola(3);
      await m.api.guardar(3, false);
    });

    test('lee las listas de resúmenes y salta lo que no tiene id', () async {
      final m = _montar(
        (_) => _json([
          _resumen,
          {'titulo': 'sin id'},
        ]),
      );
      final cola = await m.api.cola();
      expect(cola.map((p) => p.id), [3]);
    });

    test(
      'un 409 BANDEJA_LLENA lanza ErrorConocimiento con su motivo',
      () async {
        final m = _montar(
          (_) => _json({
            'mensaje': 'Bandeja llena',
            'motivo': 'BANDEJA_LLENA',
            'pendientes': 5,
            'limite': 5,
          }, 409),
        );
        await expectLater(
          m.api.pildora(3),
          throwsA(
            isA<ErrorConocimiento>()
                .having((e) => e.motivo, 'motivo', MotivoError.bandejaLlena)
                .having((e) => e.pendientes, 'pendientes', 5)
                .having((e) => e.limite, 'limite', 5)
                .having((e) => e.mensaje, 'mensaje', 'Bandeja llena')
                .having((e) => e.codigoEstado, 'codigo', 409),
          ),
        );
      },
    );

    test('el 409 BANDEJA_LLENA lee faltan; sin él, null', () async {
      for (final (cuerpo, esperado) in [
        ({'motivo': 'BANDEJA_LLENA', 'faltan': 2}, 2),
        ({'motivo': 'BANDEJA_LLENA'}, null),
      ]) {
        final m = _montar((_) => _json(cuerpo, 409));
        await expectLater(
          m.api.pildora(3),
          throwsA(
            isA<ErrorConocimiento>().having(
              (e) => e.faltan,
              'faltan',
              esperado,
            ),
          ),
        );
      }
    });

    test('un 400 OPCION_INVALIDA y un 404 son definitivos', () async {
      final m = _montar(
        (r) => r.url.path.endsWith('respuestas')
            ? _json({'motivo': 'OPCION_INVALIDA'}, 400)
            : _json({'mensaje': 'no existe'}, 404),
      );
      await expectLater(
        m.api.responder(9, clave: 'c', opcion: 7),
        throwsA(
          isA<ErrorConocimiento>().having(
            (e) => e.motivo,
            'motivo',
            MotivoError.opcionInvalida,
          ),
        ),
      );
      await expectLater(
        m.api.pildora(99),
        throwsA(
          isA<ErrorConocimiento>().having((e) => e.codigoEstado, 'c', 404),
        ),
      );
    });

    test('un 409 con HTML es otro, sin mensaje', () async {
      final m = _montar((_) => http.Response('<html>conflicto</html>', 409));
      await expectLater(
        m.api.hoy(),
        throwsA(
          isA<ErrorConocimiento>()
              .having((e) => e.motivo, 'motivo', MotivoError.otro)
              .having((e) => e.mensaje, 'mensaje', isNull),
        ),
      );
    });

    test('las tildes llegan bien sin cabecera Content-Type', () async {
      final m = _montar(
        (_) => http.Response.bytes(
          utf8.encode(jsonEncode({'id': 3, 'titulo': 'Cómo bostezan'})),
          200,
        ),
      );
      final (:valor, :json) = await m.api.pildora(3);
      expect(valor.resumen.titulo, 'Cómo bostezan');
      expect(jsonDecode(json), {'id': 3, 'titulo': 'Cómo bostezan'});
    });

    test('un 503 lanza ApiException de tipo servidor', () async {
      final m = _montar((_) => http.Response('caído', 503));
      await expectLater(
        m.api.hoy(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.tipo, 'tipo', TipoErrorApi.servidor)
              .having((e) => e is ErrorConocimiento, 'es de dominio', false),
        ),
      );
    });

    test('un 200 que no es JSON es respuestaInesperada', () async {
      final m = _montar((_) => http.Response('no es json', 200));
      await expectLater(
        m.api.hoy(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.tipo,
            'tipo',
            TipoErrorApi.respuestaInesperada,
          ),
        ),
      );
    });

    test('sin red lanza sinConexion', () async {
      final api = ApiConocimientoHttp(
        cliente: MockClient((_) async => throw http.ClientException('caído')),
        cabeceras: () async => {},
        baseUrl: 'https://ejemplo.test/api',
      );
      await expectLater(
        api.hoy(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.tipo,
            'tipo',
            TipoErrorApi.sinConexion,
          ),
        ),
      );
    });
  });

  group('enviarLectura', () {
    const premio = {
      'premio': {'monedas': 5, 'xp': 1},
      'retosProgramados': 2,
      'estado': 'FALTA_RETO',
    };

    test('201 es aceptada y nueva; el cuerpo lleva la petición', () async {
      final m = _montar((_) => _json(premio, 201));
      final r = await m.api.enviarLectura(_lectura());
      expect(r, isA<LecturaAceptada>());
      final a = r as LecturaAceptada;
      expect(a.nueva, isTrue);
      expect(a.resultado.premio.monedas, 5);
      expect(jsonDecode(m.vistas.single.cuerpo), {
        'clave': 'k-1',
        'pildoraId': 3,
        'leidaUtc': '2026-11-18T09:00:00.000Z',
      });
      expect(m.vistas.single.url, '$_base/lecturas');
    });

    test('200 es aceptada y no nueva', () async {
      final m = _montar((_) => _json(premio, 200));
      final a = await m.api.enviarLectura(_lectura()) as LecturaAceptada;
      expect(a.nueva, isFalse);
    });

    test('409 y 404 son rechazadas', () async {
      for (final codigo in [409, 404]) {
        final m = _montar((_) => _json({'mensaje': 'no'}, codigo));
        final r = await m.api.enviarLectura(_lectura());
        expect(r, isA<LecturaRechazada>());
        expect((r as LecturaRechazada).codigoHttp, codigo);
        expect(r.mensaje, 'no');
      }
    });

    test('503 y sin red son fallidas, sin lanzar', () async {
      final m = _montar((_) => http.Response('caído', 503));
      final r = await m.api.enviarLectura(_lectura());
      expect(r, isA<LecturaFallida>());
      expect((r as LecturaFallida).error.tipo, TipoErrorApi.servidor);

      final sinRed = ApiConocimientoHttp(
        cliente: MockClient((_) async => throw http.ClientException('caído')),
        cabeceras: () async => {},
        baseUrl: 'https://ejemplo.test/api',
      );
      final f = await sinRed.enviarLectura(_lectura());
      expect(f, isA<LecturaFallida>());
      expect((f as LecturaFallida).error.tipo, TipoErrorApi.sinConexion);
    });

    test('un fallo al sacar las cabeceras tampoco lanza', () async {
      final api = ApiConocimientoHttp(
        cliente: MockClient((_) async => _json(premio, 201)),
        cabeceras: () async => throw StateError('almacén cerrado'),
        baseUrl: 'https://ejemplo.test/api',
      );
      final r = await api.enviarLectura(_lectura());
      expect(r, isA<LecturaFallida>());
    });

    test('201 con «no es json» es aceptada con resultado vacío', () async {
      final m = _montar((_) => http.Response('no es json', 201));
      final r = await m.api.enviarLectura(_lectura());
      expect(r, isA<LecturaAceptada>());
      final a = r as LecturaAceptada;
      expect(a.nueva, isTrue);
      expect(a.resultado.premio.vacio, isTrue);
      expect(a.resultado.retosProgramados, 0);
    });
  });
}
