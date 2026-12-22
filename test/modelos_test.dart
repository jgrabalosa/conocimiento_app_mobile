import 'package:conocimiento_app_mobile/models/aviso.dart';
import 'package:conocimiento_app_mobile/models/hoy.dart';
import 'package:conocimiento_app_mobile/models/json.dart';
import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/premio.dart';
import 'package:conocimiento_app_mobile/models/reto.dart';
import 'package:conocimiento_app_mobile/models/ruta.dart';
import 'package:conocimiento_app_mobile/models/siguiente_match.dart';
import 'package:flutter_test/flutter_test.dart';

const _resumen = {
  'id': 3,
  'titulo': 'Por qué bostezan las farolas',
  'gancho': 'Un gancho.',
  'nivel': 2,
  'minutos': 3,
  'imagenUrl': null,
  'rama': {
    'id': 1,
    'codigo': 'mente',
    'nombre': 'Mente',
    'icono': '🧠',
    'color': '#8C7BD6',
  },
  'ruta': {'id': 4, 'titulo': 'Una ruta'},
  'estado': 'EN_COLA',
  'guardada': true,
};

void main() {
  group('json.dart', () {
    test('lo que no es del tipo esperado es null o vacío', () {
      expect(mapaDe('x'), isNull);
      expect(mapaDe({1: 2}), {'1': 2});
      expect(listaDe(5), isEmpty);
      expect(enteroDe('1'), isNull);
      expect(enteroDe(2.0), 2);
      expect(textoDe(1), isNull);
      expect(boolDe('true'), isNull);
    });
  });

  group('PildoraResumen', () {
    test('lee el JSON del contrato', () {
      final p = PildoraResumen.fromJson(_resumen);
      expect(p.id, 3);
      expect(p.nivel, 2);
      expect(p.minutos, 3);
      expect(p.rama?.nombre, 'Mente');
      expect(p.ruta?.id, 4);
      expect(p.estado, EstadoPildora.enCola);
      expect(p.guardada, isTrue);
    });

    test('con campos de otro tipo cae en los valores por defecto', () {
      final p = PildoraResumen.fromJson({
        'id': 8,
        'titulo': 5,
        'nivel': 'alto',
        'rama': 'no',
        'ruta': [],
        'guardada': 'si',
      });
      expect(p.titulo, '');
      expect(p.nivel, 1);
      expect(p.minutos, 2);
      expect(p.rama, isNull);
      expect(p.ruta, isNull);
      expect(p.guardada, isFalse);
    });

    test('un estado desconocido es nueva', () {
      expect(EstadoPildora.de('INVENTADO'), EstadoPildora.nueva);
      expect(EstadoPildora.de(null), EstadoPildora.nueva);
      expect(EstadoPildora.de('BLOQUEADA'), EstadoPildora.bloqueada);
      expect(TipoTarjeta.de('RARO'), TipoTarjeta.desconocida);
      expect(TipoTarjeta.de('CONTENIDO'), TipoTarjeta.contenido);
      expect(TipoTarjeta.de('FINAL'), TipoTarjeta.ultima);
    });

    test('visualAnimado: presente, ausente y en blanco', () {
      expect(
        Tarjeta.fromJson({
          'orden': 1,
          'visualAnimado': '{"v":"5"}',
        }).visualAnimado,
        '{"v":"5"}',
      );
      expect(Tarjeta.fromJson({'orden': 1}).visualAnimado, isNull);
      expect(
        Tarjeta.fromJson({'orden': 1, 'visualAnimado': '  '}).visualAnimado,
        isNull,
      );
    });

    test('conGuardada cambia solo la guardada', () {
      final p = PildoraCompleta(
        resumen: const PildoraResumen(id: 3, titulo: 'T'),
        leida: true,
        autores: const ['A'],
      );
      final g = p.conGuardada(true);
      expect(g.resumen.guardada, isTrue);
      expect(g.resumen.titulo, 'T');
      expect(g.leida, isTrue);
      expect(g.autores, ['A']);
      expect(p.resumen.guardada, isFalse);
    });

    test('sin id lanza FormatException y en una lista se salta', () {
      expect(() => PildoraResumen.fromJson({}), throwsFormatException);
      final lista = resumenesDe([
        _resumen,
        {'titulo': 'sin id'},
        'basura',
        {...(_resumen), 'id': 5},
      ]);
      expect(lista.map((p) => p.id), [3, 5]);
      expect(resumenesDe(null), isEmpty);
    });

    test('copia cambia solo estado y guardada', () {
      final p = PildoraResumen.fromJson(
        _resumen,
      ).copia(estado: EstadoPildora.hecha, guardada: false);
      expect(p.estado, EstadoPildora.hecha);
      expect(p.guardada, isFalse);
      expect(p.titulo, 'Por qué bostezan las farolas');
    });
  });

  group('PildoraCompleta', () {
    test('lee la raíz como resumen y ordena las tarjetas por orden', () {
      final p = PildoraCompleta.fromJson({
        ..._resumen,
        'tipo': 'CONCEPTO',
        'tarjetas': [
          {'orden': 3, 'tipo': 'FINAL', 'texto': 'c'},
          {'orden': 1, 'tipo': 'NORI_APERTURA', 'texto': 'a'},
          {'orden': 2, 'tipo': 'CONTENIDO', 'texto': 'b', 'visualSvg': ' '},
        ],
        'fuentes': [
          {'titulo': 'F', 'anio': 1990, 'tipo': 'LIBRO'},
        ],
        'autores': ['X', 4],
        'audioUrl': '  ',
        'leida': true,
        'retoInmediato': {
          'id': 9,
          'enunciado': '¿?',
          'opciones': ['a', 'b'],
        },
      });
      expect(p.resumen.id, 3);
      expect(p.tarjetas.map((t) => t.texto), ['a', 'b', 'c']);
      expect(p.tarjetas.first.tipo, TipoTarjeta.noriApertura);
      expect(p.tarjetas[1].visualSvg, isNull);
      expect(p.fuentes.single.anio, 1990);
      expect(p.autores, ['X']);
      expect(p.audioUrl, isNull);
      expect(p.leida, isTrue);
      expect(p.retoInmediato?.id, 9);
    });

    test('con {} lanza (sin id); con solo el id, valores por defecto', () {
      expect(() => PildoraCompleta.fromJson({}), throwsFormatException);
      final p = PildoraCompleta.fromJson({'id': 1, 'tarjetas': 'no'});
      expect(p.tarjetas, isEmpty);
      expect(p.leida, isFalse);
      expect(p.retoInmediato, isNull);
    });
  });

  group('Premio, Reto y respuestas', () {
    test('Premio', () {
      final p = Premio.fromJson({
        'monedas': 5,
        'xp': 1,
        'logros': ['A', 2],
        'topeAlcanzado': true,
      });
      expect(p.monedas, 5);
      expect(p.logros, ['A']);
      expect(p.topeAlcanzado, isTrue);
      expect(p.vacio, isFalse);
      expect(Premio.fromJson({}).vacio, isTrue);
      expect(Premio.fromJson('x').monedas, 0);
    });

    test('Bandeja salta el reto sin id y lee el día', () {
      final b = Bandeja.fromJson({
        'limite': 5,
        'pendientes': 3,
        'retos': [
          {
            'id': 9,
            'enunciado': 'e',
            'opciones': ['a'],
            'pildora': {'id': 3, 'titulo': 'T'},
            'leidaEl': '2026-11-16',
          },
          {'enunciado': 'sin id'},
        ],
      });
      expect(b.retos, hasLength(1));
      expect(b.retos.single.pildoraId, 3);
      expect(b.retos.single.pildoraTitulo, 'T');
      expect(b.retos.single.leidaEl, DateTime(2026, 11, 16));
      expect(Bandeja.fromJson({}).limite, 5);
    });

    test('atrasados y faltan: presentes y ausentes', () {
      final b = Bandeja.fromJson({
        'limite': 8,
        'pendientes': 6,
        'atrasados': 6,
        'faltan': 2,
        'retos': [],
      });
      expect((b.atrasados, b.faltan), (6, 2));
      final vacia = Bandeja.fromJson({});
      expect((vacia.atrasados, vacia.faltan), (0, 0));
      expect(RespuestaReto.fromJson({'faltan': 1}).faltan, 1);
      expect(RespuestaReto.fromJson({}).faltan, 0);
      expect(BandejaResumen.fromJson({'faltan': 2}).faltan, 2);
      expect(BandejaResumen.fromJson({}).faltan, 0);
    });

    group('BandejaResumen.primero', () {
      test('completo', () {
        final p = BandejaResumen.fromJson({
          'pendientes': 1,
          'primero': {
            'pildoraId': 7,
            'titulo': 'Por qué bostezan las farolas',
            'leidaEl': '2026-12-21',
            'rama': {
              'id': 1,
              'codigo': 'mente',
              'nombre': 'Mente',
              'color': '#8C7BD6',
            },
            'portadaSvg': '<svg/>',
          },
        }).primero;
        expect(p, isNotNull);
        expect(p!.pildoraId, 7);
        expect(p.titulo, 'Por qué bostezan las farolas');
        expect(p.leidaEl, '2026-12-21');
        expect(p.rama?.codigo, 'mente');
        expect(p.rama?.color, '#8C7BD6');
        expect(p.portadaSvg, '<svg/>');
      });

      test('null, ausente o roto: null', () {
        expect(BandejaResumen.fromJson({'primero': null}).primero, isNull);
        expect(BandejaResumen.fromJson({'pendientes': 2}).primero, isNull);
        expect(BandejaResumen.fromJson({'primero': 'raro'}).primero, isNull);
        expect(BandejaResumen.fromJson({'primero': {}}).primero, isNull);
        expect(
          BandejaResumen.fromJson({
            'primero': {'titulo': 'sin id'},
          }).primero,
          isNull,
        );
      });

      test('con la rama rota o sin portada, lo demás se queda', () {
        final p = BandejaResumen.fromJson({
          'primero': {
            'pildoraId': 7,
            'titulo': 'T',
            'rama': {'codigo': 'sin id'},
            'portadaSvg': '  ',
          },
        }).primero;
        expect(p?.titulo, 'T');
        expect(p?.rama, isNull);
        expect(p?.portadaSvg, isNull);
      });
    });

    test('RespuestaReto', () {
      final r = RespuestaReto.fromJson({
        'acierto': true,
        'correcta': 1,
        'explicacion': 'porque sí',
        'premio': {'monedas': 5, 'xp': 1},
        'vuelveEnDias': 4,
        'pendientes': 2,
        'pildoraHecha': true,
      });
      expect(r.acierto, isTrue);
      expect(r.premio.monedas, 5);
      expect(r.vuelveEnDias, 4);
      expect(r.pildoraHecha, isTrue);
      final vacia = RespuestaReto.fromJson({});
      expect(vacia.acierto, isFalse);
      expect(vacia.vuelveEnDias, isNull);
    });
  });

  group('Lectura', () {
    test('PeticionLectura va y vuelve por JSON', () {
      final p = PeticionLectura(
        clave: 'k',
        pildoraId: 3,
        leidaUtc: DateTime.utc(2026, 11, 18, 9),
      );
      expect(p.toJson()['leidaUtc'], '2026-11-18T09:00:00.000Z');
      final otra = PeticionLectura.desdeJson(p.toJson())!;
      expect(otra.clave, 'k');
      expect(otra.pildoraId, 3);
      expect(otra.leidaUtc, p.leidaUtc);
    });

    test('desdeJson es null si falta algo', () {
      expect(PeticionLectura.desdeJson({'clave': 'k'}), isNull);
      expect(PeticionLectura.desdeJson('x'), isNull);
      expect(
        PeticionLectura.desdeJson({
          'clave': 'k',
          'pildoraId': 1,
          'leidaUtc': 'no es fecha',
        }),
        isNull,
      );
    });

    test('ResultadoLectura', () {
      final r = ResultadoLectura.fromJson({
        'premio': {'monedas': 5},
        'retoInmediato': {'id': 9, 'enunciado': 'e', 'opciones': <Object>[]},
        'retosProgramados': 2,
        'estado': 'FALTA_RETO',
      });
      expect(r.retoInmediato?.id, 9);
      expect(r.retosProgramados, 2);
      expect(r.estado, EstadoPildora.faltaReto);
      expect(ResultadoLectura.fromJson({}).estado, EstadoPildora.nueva);
    });
  });

  group('Rutas, Hoy, Match y Aviso', () {
    test('RutaDetalle con niveles', () {
      final r = RutaDetalle.fromJson({
        'id': 4,
        'titulo': 'R',
        'hechas': 2,
        'total': 9,
        'niveles': [
          {
            'nivel': 1,
            'abierto': true,
            'total': 3,
            'pildoras': [
              _resumen,
              {'sin': 'id'},
            ],
          },
          {'abierto': true},
        ],
      });
      expect(r.ruta.hechas, 2);
      expect(r.niveles, hasLength(1));
      expect(r.niveles.single.pildoras, hasLength(1));
      expect(
        RutaResumen.lista([
          {'id': 1},
          {},
        ]).length,
        1,
      );
    });

    test('Hoy con {} es const Hoy()', () {
      final h = Hoy.fromJson({});
      expect(h.siguiente, isNull);
      expect(h.bandeja.limite, 5);
      expect(h.racha.hoyCuenta, isFalse);
      expect(Hoy.fromJson(null).hechasHoy, 0);
    });

    test('Hoy completo', () {
      final h = Hoy.fromJson({
        'siguiente': _resumen,
        'motivo': 'FALTA_RETO',
        'bandeja': {'pendientes': 3, 'limite': 5},
        'racha': {'dias': 4, 'hoyCuenta': true},
        'rutaEnCurso': {'id': 4, 'titulo': 'R', 'hechas': 2, 'total': 9},
        'hechasHoy': 1,
      });
      expect(h.siguiente?.id, 3);
      expect(h.motivo, MotivoHoy.faltaReto);
      expect(h.bandeja.pendientes, 3);
      expect(h.racha.dias, 4);
      expect(h.rutaEnCurso?.total, 9);
      expect(MotivoHoy.de('otro'), isNull);
    });

    test('Hoy lee portadaSvg, protectores y protegidaAyer', () {
      final h = Hoy.fromJson({
        'portadaSvg': '<svg></svg>',
        'racha': {'dias': 4, 'protectores': 2, 'protegidaAyer': true},
      });
      expect(h.portadaSvg, '<svg></svg>');
      expect(h.racha.protectores, 2);
      expect(h.racha.protegidaAyer, isTrue);
    });

    test('Hoy sin los campos nuevos usa sus valores por defecto', () {
      final h = Hoy.fromJson({
        'racha': {'dias': 4},
      });
      expect(h.portadaSvg, isNull);
      expect(h.racha.protectores, 0);
      expect(h.racha.protegidaAyer, isFalse);
      expect(Hoy.fromJson({'portadaSvg': '  '}).portadaSvg, isNull);
      expect(Hoy.fromJson({'bandeja': {}}).bandeja.faltan, 0);
    });

    test('SiguienteMatch y AvisoDiario', () {
      final s = SiguienteMatch.fromJson({
        'pildora': _resumen,
        'hayContenido': true,
      });
      expect(s.pildora?.id, 3);
      expect(SiguienteMatch.fromJson({'pildora': null}).hayContenido, isFalse);
      final a = AvisoDiario.fromJson({'activo': 'x', 'hora': 5});
      expect(a.activo, isTrue);
      expect(a.hora, '20:00');
      expect(a.copia(hora: '08:30').toJson(), {
        'activo': true,
        'hora': '08:30',
      });
    });
  });
}
