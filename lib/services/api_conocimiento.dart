import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../models/aviso.dart';
import '../models/biblioteca.dart';
import '../models/categoria_conocimiento.dart';
import '../models/hoy.dart';
import '../models/json.dart';
import '../models/lectura.dart';
import '../models/match.dart';
import '../models/pildora.dart';
import '../models/preferencia_categoria.dart';
import '../models/primera_pildora.dart';
import '../models/reto.dart';
import '../models/ruta.dart';
import '../models/siguiente_match.dart';
import '../models/temas.dart';

enum EstadoColeccion { leida, guardada }

/// Lo que contestó el servidor, entendido y tal cual: así se puede guardar en
/// el móvil sin perder nada.
typedef Leido<T> = ({T valor, String json});

/// Lo que las pantallas piden al backend de Conocimiento. Sin estado: varias
/// pantallas pueden llamar a la vez.
///
/// Sin red, los métodos lanzan la `ApiException` del core (`sinConexion` o
/// `timeout`). [enviarLectura] es la excepción: nunca lanza, porque la llama
/// una cola que reintenta.
abstract interface class ApiConocimiento {
  /// Los temas con sus subtemas, y cuáles quiere.
  Future<TemasUsuario> temas();

  /// Deja apagados esos subtemas y encendidos los demás. Lanza
  /// `faltaUnTema` si los apaga todos.
  Future<TemasUsuario> guardarTemas(Set<int> apagados);

  /// Unas cuantas que aún no tiene. Con [subtemaId], solo de ese; [excluir] son
  /// las que ya se tienen en la mano o se acaban de decidir.
  Future<LoteMatch> match({int? subtemaId, Set<int> excluir});

  /// «Deshacer» un «No».
  Future<void> deshacerDescarte(int id);

  /// La colección entera. Las pantallas la piden por `CopiasMovil`.
  Future<Leido<Biblioteca>> biblioteca();
  Future<List<CategoriaConocimiento>> categorias();
  Future<List<PreferenciaCategoria>> preferencias();
  Future<List<PreferenciaCategoria>> guardarPreferencias(
    List<PreferenciaCategoria> nuevas,
  );
  Future<Hoy> hoy();

  /// Las pantallas la piden por `CopiasMovil`.
  Future<Leido<PildoraCompleta>> pildora(int id);
  Future<ResultadoEnvioLectura> enviarLectura(PeticionLectura peticion);
  Future<Bandeja> bandeja();
  Future<RespuestaReto> responder(
    int retoId, {
    required String clave,
    required int opcion,
  });
  Future<List<RutaResumen>> rutas({int? ramaId});
  Future<RutaDetalle> ruta(int id);
  Future<SiguienteMatch> siguienteMatch();

  /// Las portadas entre las que se elige la primera píldora. Un servidor sin
  /// actualizar contesta 400 o 404.
  Future<List<PrimeraPildora>> primeras();
  Future<void> ponerEnCola(int id);
  Future<void> quitarDeCola(int id);
  Future<List<PildoraResumen>> cola();
  Future<void> descartar(int id);
  Future<void> guardar(int id, bool guardar);
  Future<void> valorar(int id, int puntuacion, {String? nota});
  Future<List<PildoraResumen>> coleccion({
    int? categoriaId,
    EstadoColeccion? estado,
  });
  Future<AvisoDiario> aviso();
  Future<AvisoDiario> guardarAviso(AvisoDiario aviso);
}

/// No se llega al servidor (sin conexión, o tarda demasiado).
bool esSinRed(Object error) =>
    error is ApiException &&
    (error.tipo == TipoErrorApi.sinConexion ||
        error.tipo == TipoErrorApi.timeout);

enum MotivoError {
  bandejaLlena,
  nivelCerrado,
  retoNoPendiente,
  opcionInvalida,
  faltaUnTema,
  otro,
}

/// Un 400, 404 o 409 del backend: definitivo, con su motivo.
class ErrorConocimiento extends ApiException {
  const ErrorConocimiento(
    this.motivo, {
    required int codigo,
    this.mensaje,
    this.pendientes,
    this.limite,
    this.faltan,
    super.cuerpo,
  }) : super(TipoErrorApi.peticionInvalida, codigoEstado: codigo);

  factory ErrorConocimiento.deCuerpo(int codigo, String cuerpo) {
    Map<String, Object?>? m;
    try {
      m = mapaDe(jsonDecode(cuerpo));
    } on FormatException {
      m = null;
    }
    if (m == null) {
      return ErrorConocimiento(
        MotivoError.otro,
        codigo: codigo,
        cuerpo: cuerpo,
      );
    }
    return ErrorConocimiento(
      switch (textoDe(m['motivo'])) {
        'BANDEJA_LLENA' => MotivoError.bandejaLlena,
        'NIVEL_CERRADO' => MotivoError.nivelCerrado,
        'RETO_NO_PENDIENTE' => MotivoError.retoNoPendiente,
        'OPCION_INVALIDA' => MotivoError.opcionInvalida,
        'FALTA_UN_TEMA' => MotivoError.faltaUnTema,
        _ => MotivoError.otro,
      },
      codigo: codigo,
      mensaje: textoDe(m['mensaje']),
      pendientes: enteroDe(m['pendientes']),
      limite: enteroDe(m['limite']),
      faltan: enteroDe(m['faltan']),
      cuerpo: cuerpo,
    );
  }

  final MotivoError motivo;
  final String? mensaje;
  final int? pendientes;
  final int? limite;
  final int? faltan;

  int get codigo => codigoEstado ?? 0;

  @override
  String toString() => 'ErrorConocimiento(${motivo.name}, HTTP $codigo)';
}

sealed class ResultadoEnvioLectura {
  const ResultadoEnvioLectura();
}

/// El servidor la guardó. [nueva] es un 201; un 200 es una clave repetida.
class LecturaAceptada extends ResultadoEnvioLectura {
  const LecturaAceptada(this.resultado, {required this.nueva});

  final ResultadoLectura resultado;
  final bool nueva;
}

/// 400, 404 o 409: reintentar no cambia nada.
class LecturaRechazada extends ResultadoEnvioLectura {
  const LecturaRechazada(this.codigoHttp, this.mensaje);

  final int codigoHttp;
  final String? mensaje;
}

/// Lo demás (sin red, 5xx...): se reintenta con la misma clave.
class LecturaFallida extends ResultadoEnvioLectura {
  const LecturaFallida(this.error);

  final ApiException error;
}

/// El cuerpo en UTF-8, diga lo que diga la cabecera: `Response.body` decodifica
/// en latin1 si falta `Content-Type`, y los textos llevan tildes.
String cuerpoDe(http.Response r) =>
    utf8.decode(r.bodyBytes, allowMalformed: true);

class ApiConocimientoHttp implements ApiConocimiento {
  ApiConocimientoHttp({
    http.Client? cliente,
    Future<Map<String, String>> Function()? cabeceras,
    this.baseUrl = ApiServiceCore.baseUrl,
  }) : _cliente = cliente ?? ApiServiceCore.cliente,
       _cabeceras = cabeceras ?? ApiServiceCore.getHeaders;

  final String baseUrl;
  final http.Client _cliente;
  final Future<Map<String, String>> Function() _cabeceras;

  Future<http.Response> _pedir(
    Future<http.Response> Function(Map<String, String> cabeceras) peticion,
  ) async {
    final cabeceras = await _cabeceras();
    final r = await ApiServiceCore.enviar(() => peticion(cabeceras));
    // 400, 404 y 409 son definitivos y traen el motivo.
    if (const [400, 404, 409].contains(r.statusCode)) {
      throw ErrorConocimiento.deCuerpo(r.statusCode, cuerpoDe(r));
    }
    ApiServiceCore.verificar(r, ok: const [200, 201, 204]);
    return r;
  }

  Uri _uri(String ruta, [Map<String, String>? query]) => Uri.parse(
    '$baseUrl/conocimiento/$ruta',
  ).replace(queryParameters: query == null || query.isEmpty ? null : query);

  Future<http.Response> _get(String ruta, [Map<String, String>? query]) =>
      _pedir((h) => _cliente.get(_uri(ruta, query), headers: h));

  Future<http.Response> _post(String ruta, [Object? cuerpo]) => _pedir(
    (h) => _cliente.post(
      _uri(ruta),
      headers: h,
      body: cuerpo == null ? null : jsonEncode(cuerpo),
    ),
  );

  Future<http.Response> _put(String ruta, [Object? cuerpo]) => _pedir(
    (h) => _cliente.put(
      _uri(ruta),
      headers: h,
      body: cuerpo == null ? null : jsonEncode(cuerpo),
    ),
  );

  Future<http.Response> _delete(String ruta) =>
      _pedir((h) => _cliente.delete(_uri(ruta), headers: h));

  /// El JSON del cuerpo, leído dentro de `parsear`.
  T _leer<T>(http.Response r, T Function(Object? json) lector) =>
      ApiServiceCore.parsear(() => lector(jsonDecode(cuerpoDe(r))));

  Leido<T> _leerConTexto<T>(http.Response r, T Function(Object? json) lector) =>
      (valor: _leer(r, lector), json: cuerpoDe(r));

  @override
  Future<TemasUsuario> temas() async =>
      _leer(await _get('temas'), TemasUsuario.fromJson);

  @override
  Future<TemasUsuario> guardarTemas(Set<int> apagados) async => _leer(
    await _put('temas', {'apagados': apagados.toList()..sort()}),
    TemasUsuario.fromJson,
  );

  @override
  Future<LoteMatch> match({
    int? subtemaId,
    Set<int> excluir = const {},
  }) async => _leer(
    await _get('match', {
      if (subtemaId != null) 'subtemaId': '$subtemaId',
      if (excluir.isNotEmpty) 'excluir': excluir.join(','),
    }),
    LoteMatch.fromJson,
  );

  @override
  Future<void> deshacerDescarte(int id) async {
    await _delete('pildoras/$id/descartar');
  }

  @override
  Future<Leido<Biblioteca>> biblioteca() async =>
      _leerConTexto(await _get('biblioteca'), Biblioteca.fromJson);

  @override
  Future<List<CategoriaConocimiento>> categorias() async {
    final r = await _get('categorias');
    return _leer(r, (j) {
      final salida = <CategoriaConocimiento>[];
      for (final e in listaDe(j)) {
        final m = mapaDe(e);
        if (m != null && enteroDe(m['categoriaId']) != null) {
          salida.add(CategoriaConocimiento.fromJson(m));
        }
      }
      return salida;
    });
  }

  @override
  Future<List<PreferenciaCategoria>> preferencias() async =>
      _leer(await _get('preferencias'), _preferenciasDe);

  @override
  Future<List<PreferenciaCategoria>> guardarPreferencias(
    List<PreferenciaCategoria> nuevas,
  ) async => _leer(
    await _put('preferencias', nuevas.map((p) => p.toJson()).toList()),
    _preferenciasDe,
  );

  static List<PreferenciaCategoria> _preferenciasDe(Object? j) {
    final salida = <PreferenciaCategoria>[];
    for (final e in listaDe(j)) {
      final m = mapaDe(e);
      if (m != null &&
          enteroDe(m['categoriaId']) != null &&
          textoDe(m['estado']) != null) {
        salida.add(PreferenciaCategoria.fromJson(m));
      }
    }
    return salida;
  }

  @override
  Future<Hoy> hoy() async => _leer(await _get('hoy'), Hoy.fromJson);

  @override
  Future<Leido<PildoraCompleta>> pildora(int id) async =>
      _leerConTexto(await _get('pildoras/$id'), PildoraCompleta.fromJson);

  @override
  Future<ResultadoEnvioLectura> enviarLectura(PeticionLectura peticion) async {
    try {
      final r = await _post('lecturas', peticion.toJson());
      ResultadoLectura resultado;
      try {
        resultado = ResultadoLectura.fromJson(jsonDecode(cuerpoDe(r)));
      } catch (_) {
        // Está guardada: reintentarla no cambia nada.
        resultado = const ResultadoLectura();
      }
      return LecturaAceptada(resultado, nueva: r.statusCode == 201);
    } on ErrorConocimiento catch (e) {
      return LecturaRechazada(e.codigo, e.mensaje);
    } on ApiException catch (e) {
      return LecturaFallida(e);
    } catch (e) {
      return LecturaFallida(
        ApiException(TipoErrorApi.sinConexion, cuerpo: '$e'),
      );
    }
  }

  @override
  Future<Bandeja> bandeja() async =>
      _leer(await _get('bandeja'), Bandeja.fromJson);

  @override
  Future<RespuestaReto> responder(
    int retoId, {
    required String clave,
    required int opcion,
  }) async => _leer(
    await _post('retos/$retoId/respuestas', {'clave': clave, 'opcion': opcion}),
    RespuestaReto.fromJson,
  );

  @override
  Future<List<RutaResumen>> rutas({int? ramaId}) async => _leer(
    await _get('rutas', {if (ramaId != null) 'ramaId': '$ramaId'}),
    RutaResumen.lista,
  );

  @override
  Future<RutaDetalle> ruta(int id) async =>
      _leer(await _get('rutas/$id'), RutaDetalle.fromJson);

  @override
  Future<SiguienteMatch> siguienteMatch() async =>
      _leer(await _get('pildoras/siguiente'), SiguienteMatch.fromJson);

  @override
  Future<List<PrimeraPildora>> primeras() async =>
      _leer(await _get('pildoras/primeras'), PrimeraPildora.lista);

  @override
  Future<void> ponerEnCola(int id) async {
    await _post('pildoras/$id/cola');
  }

  @override
  Future<void> quitarDeCola(int id) async {
    await _delete('pildoras/$id/cola');
  }

  @override
  Future<List<PildoraResumen>> cola() async =>
      _leer(await _get('cola'), resumenesDe);

  @override
  Future<void> descartar(int id) async {
    await _post('pildoras/$id/descartar');
  }

  @override
  Future<void> guardar(int id, bool guardar) async {
    await _put('pildoras/$id/guardar', {'guardar': guardar});
  }

  @override
  Future<void> valorar(int id, int puntuacion, {String? nota}) async {
    await _post('pildoras/$id/valoracion', {
      'puntuacion': puntuacion,
      'notaPersonal': ?nota,
    });
  }

  @override
  Future<List<PildoraResumen>> coleccion({
    int? categoriaId,
    EstadoColeccion? estado,
  }) async => _leer(
    await _get('pildoras/coleccion', {
      if (categoriaId != null) 'categoriaId': '$categoriaId',
      if (estado != null) 'estado': estado.name.toUpperCase(),
    }),
    resumenesDe,
  );

  @override
  Future<AvisoDiario> aviso() async =>
      _leer(await _get('aviso'), AvisoDiario.fromJson);

  @override
  Future<AvisoDiario> guardarAviso(AvisoDiario aviso) async =>
      _leer(await _put('aviso', aviso.toJson()), AvisoDiario.fromJson);
}
