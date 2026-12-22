import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart' show TipoErrorApi;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/json.dart';
import '../models/lectura.dart';
import 'api_conocimiento.dart';

/// Una lectura terminada que aún no ha llegado al backend.
@immutable
class LecturaPendiente {
  const LecturaPendiente({
    required this.peticion,
    required this.usuarioId,
    this.intentos = 0,
    this.proximoIntentoUtc,
  });

  final PeticionLectura peticion;

  /// De quién es: solo se envía con la sesión de ese usuario abierta.
  final int usuarioId;

  /// Intentos fallidos (5xx, sin red…).
  final int intentos;

  /// No antes de esto, salvo que se fuerce. `null`: ya.
  final DateTime? proximoIntentoUtc;

  String get clave => peticion.clave;

  LecturaPendiente conFallo(DateTime proximo) => LecturaPendiente(
    peticion: peticion,
    usuarioId: usuarioId,
    intentos: intentos + 1,
    proximoIntentoUtc: proximo.toUtc(),
  );

  /// La misma con otro dueño: el invitado se ha juntado con una cuenta que ya
  /// existía. El cuerpo no cambia.
  LecturaPendiente conDueno(int nuevo) => LecturaPendiente(
    peticion: peticion,
    usuarioId: nuevo,
    intentos: intentos,
    proximoIntentoUtc: proximoIntentoUtc,
  );

  Map<String, Object?> toJson() => {
    'peticion': peticion.toJson(),
    'usuarioId': usuarioId,
    'intentos': intentos,
    'proximoIntentoUtc': proximoIntentoUtc?.toIso8601String(),
  };

  static LecturaPendiente? desdeJson(Object? json) {
    final m = mapaDe(json);
    final peticion = PeticionLectura.desdeJson(m?['peticion']);
    final usuarioId = enteroDe(m?['usuarioId']);
    if (m == null || peticion == null || usuarioId == null) return null;
    return LecturaPendiente(
      peticion: peticion,
      usuarioId: usuarioId,
      intentos: enteroDe(m['intentos']) ?? 0,
      proximoIntentoUtc: DateTime.tryParse(
        textoDe(m['proximoIntentoUtc']) ?? '',
      )?.toUtc(),
    );
  }
}

/// Programa una llamada. En la app, un [Timer]; en los tests, un falso.
typedef Programador = Timer Function(Duration espera, void Function() accion);

/// Dónde se guarda la cola. En la app, [AlmacenPreferencias]; en los tests,
/// uno que puede fallar.
abstract interface class AlmacenCola {
  /// El texto guardado en [clave], o `null`. Lanza si no se puede leer.
  Future<String?> leer(String clave);

  /// Guarda [valor] en [clave]. `false` (o una excepción) si no quedó
  /// guardado.
  Future<bool> escribir(String clave, String valor);
}

/// [AlmacenCola] sobre `SharedPreferences`.
class AlmacenPreferencias implements AlmacenCola {
  const AlmacenPreferencias();

  @override
  Future<String?> leer(String clave) async =>
      (await SharedPreferences.getInstance()).getString(clave);

  @override
  Future<bool> escribir(String clave, String valor) async =>
      (await SharedPreferences.getInstance()).setString(clave, valor);
}

/// La cola de lecturas terminadas, persistente. Copiada de la de sesiones de
/// Norday Focus y recortada.
///
/// - **5xx, 429 o sin respuesta**: se queda y se reintenta con la misma clave
///   y el mismo cuerpo, con una espera que crece ([esperaTras]) y en cuanto se
///   fuerza (al terminar otra lectura, al arrancar y al volver a la app).
/// - **400, 404 y 409**: definitivos. Sale de la cola y no se reintenta.
/// - **200/201**: enviada. Sale de la cola.
class ColaLecturas {
  ColaLecturas({
    required this.api,
    required this.usuarioActual,
    DateTime Function()? ahora,
    Programador? programar,
    this.almacen = const AlmacenPreferencias(),
    this.esperaBase = const Duration(seconds: 30),
    this.esperaMaxima = const Duration(minutes: 30),
    this.antiguedadMaxima = const Duration(days: 7),
    this.clavePendientes = 'conocimiento_cola_lecturas',
  }) : _ahora = ahora ?? DateTime.now,
       _programar = programar ?? Timer.new;

  final ApiConocimiento api;
  final AlmacenCola almacen;

  /// El usuario con la sesión abierta, o `null`.
  final Future<int?> Function() usuarioActual;
  final DateTime Function() _ahora;
  final Programador _programar;

  /// Espera tras el primer fallo; se dobla en cada fallo siguiente.
  final Duration esperaBase;
  final Duration esperaMaxima;

  /// Una lectura de hace más de esto ya no se envía: el backend no la admite.
  final Duration antiguedadMaxima;
  final String clavePendientes;

  final ValueNotifier<List<LecturaPendiente>> _pendientes = ValueNotifier(
    const [],
  );
  final Map<String, ResultadoEnvioLectura> _ultimos = {};

  /// Lo que falta por enviar, de todos los usuarios del móvil, por orden de
  /// llegada.
  ValueListenable<List<LecturaPendiente>> get pendientes => _pendientes;

  Timer? _temporizador;
  Future<void>? _enCurso;
  bool _repetir = false;
  bool _repetirForzado = false;
  bool _cargada = false;

  /// El usuario de la última pasada: solo por lo suyo se programa otra.
  int? _usuario;

  /// [esperaBase] × 2^(intentos − 1), sin pasar de [esperaMaxima].
  Duration esperaTras(int intentos) {
    if (intentos <= 0) return Duration.zero;
    final factor = math.pow(2, math.min(intentos - 1, 20)).toInt();
    final ms = esperaBase.inMilliseconds * factor;
    return Duration(milliseconds: math.min(ms, esperaMaxima.inMilliseconds));
  }

  /// El último resultado de enviar [clave] en esta ejecución, o `null`.
  ResultadoEnvioLectura? resultadoDe(String clave) => _ultimos[clave];

  /// Lee la cola guardada. Si la lectura falla no se da por cargada, y nada se
  /// escribe hasta leerla: si no, el siguiente guardado pisaría lo que hubiera.
  Future<bool> cargar() async {
    if (_cargada) return true;
    try {
      final crudo = await almacen.leer(clavePendientes);
      // Dos cargas a la vez: la que llega segunda no pisa lo ya encolado.
      if (_cargada) return true;
      _pendientes.value = List.unmodifiable([
        for (final e in _decodificar(crudo)) ?LecturaPendiente.desdeJson(e),
      ]);
      _cargada = true;
    } catch (e) {
      debugPrint('ColaLecturas: no se pudo leer la cola: $e');
    }
    return _cargada;
  }

  List<Object?> _decodificar(String? crudo) {
    if (crudo == null) return const [];
    try {
      return listaDe(jsonDecode(crudo));
    } catch (_) {
      return const [];
    }
  }

  /// Mete [peticion] en la cola y la guarda. `true` si quedó guardada. Si ya
  /// estaba (misma clave), `true` sin tocar nada. Si no se pudo guardar, sale
  /// otra vez de la memoria y devuelve `false`. No lanza.
  Future<bool> encolar(
    PeticionLectura peticion, {
    required int usuarioId,
  }) async {
    if (!await cargar()) return false;
    if (_pendientes.value.any((e) => e.clave == peticion.clave)) return true;
    _pendientes.value = List.unmodifiable([
      ..._pendientes.value,
      LecturaPendiente(peticion: peticion, usuarioId: usuarioId),
    ]);
    if (await _guardar()) return true;
    _quitar(peticion.clave);
    return false;
  }

  /// Pasa a [a] las lecturas de [de]: el invitado que se ha juntado con una
  /// cuenta. Espera a la pasada en curso. Devuelve cuántas pasó (0 si no se
  /// pudo guardar).
  Future<int> cambiarDueno({required int de, required int a}) async {
    if (de == a || !await cargar()) return 0;
    for (var enCurso = _enCurso; enCurso != null; enCurso = _enCurso) {
      await enCurso;
    }
    final antes = _pendientes.value;
    final n = antes.where((e) => e.usuarioId == de).length;
    if (n == 0) return 0;
    _pendientes.value = List.unmodifiable([
      for (final e in antes) e.usuarioId == de ? e.conDueno(a) : e,
    ]);
    if (await _guardar()) return n;
    _pendientes.value = antes;
    return 0;
  }

  /// Envía lo del usuario actual que ya toca, o todo lo suyo con [forzar]. Uno
  /// detrás de otro. Si ya hay un envío en curso, espera a que acabe y vuelve
  /// a pasar.
  Future<void> procesar({bool forzar = false}) {
    final enCurso = _enCurso;
    if (enCurso != null) {
      _repetir = true;
      _repetirForzado = _repetirForzado || forzar;
      return enCurso;
    }
    final hecho = Completer<void>();
    _enCurso = hecho.future;
    unawaited(_bucle(forzar, hecho));
    return hecho.future;
  }

  /// Entre comprobar [_repetir] y soltar [_enCurso] no hay ningún `await`:
  /// nadie puede colarse y quedarse sin su pasada.
  Future<void> _bucle(bool forzar, Completer<void> hecho) async {
    var f = forzar;
    try {
      while (true) {
        _repetir = false;
        try {
          await _pasada(f);
        } catch (e) {
          debugPrint('ColaLecturas: pasada fallida: $e');
        }
        if (!_repetir) break;
        f = _repetirForzado;
        _repetirForzado = false;
      }
      _programarSiguiente();
    } finally {
      _enCurso = null;
      hecho.complete();
    }
  }

  Future<void> _pasada(bool forzar) async {
    if (!await cargar()) return;
    await _descartarAntiguas();
    final usuario = await usuarioActual();
    _usuario = usuario;
    if (usuario == null) return;
    final ahora = _ahora().toUtc();
    final candidatos = _pendientes.value
        .where(
          (e) =>
              e.usuarioId == usuario &&
              (forzar ||
                  e.proximoIntentoUtc == null ||
                  !e.proximoIntentoUtc!.isAfter(ahora)),
        )
        .toList();
    for (final envio in candidatos) {
      // Antes de cada envío: si ha entrado otra cuenta a mitad de pasada, el
      // token ya es el suyo y esta lectura no se manda con él.
      if (await usuarioActual() != envio.usuarioId) return;
      final resultado = await api.enviarLectura(envio.peticion);
      _ultimos[envio.clave] = resultado;
      switch (resultado) {
        case LecturaAceptada():
          _quitar(envio.clave);
        case LecturaRechazada(:final codigoHttp, :final mensaje):
          debugPrint('ColaLecturas: rechazada ($codigoHttp): $mensaje');
          _quitar(envio.clave);
        case LecturaFallida():
          _sustituir(
            envio.conFallo(
              _ahora().toUtc().add(esperaTras(envio.intentos + 1)),
            ),
          );
      }
      await _guardar();
      // Sin red, las demás fallarían igual, y cada una puede tardar 15 s.
      if (resultado case LecturaFallida(:final error)
          when error.tipo == TipoErrorApi.sinConexion ||
              error.tipo == TipoErrorApi.timeout) {
        return;
      }
    }
  }

  Future<void> _descartarAntiguas() async {
    final limite = _ahora().toUtc().subtract(antiguedadMaxima);
    final quedan = [
      for (final e in _pendientes.value)
        if (!e.peticion.leidaUtc.isBefore(limite)) e,
    ];
    if (quedan.length == _pendientes.value.length) return;
    _pendientes.value = List.unmodifiable(quedan);
    await _guardar();
  }

  void _quitar(String clave) {
    _pendientes.value = List.unmodifiable(
      _pendientes.value.where((e) => e.clave != clave),
    );
  }

  void _sustituir(LecturaPendiente nueva) {
    _pendientes.value = List.unmodifiable([
      for (final e in _pendientes.value) e.clave == nueva.clave ? nueva : e,
    ]);
  }

  /// Un solo temporizador, al reintento que antes toque.
  void _programarSiguiente() {
    _temporizador?.cancel();
    _temporizador = null;
    DateTime? siguiente;
    for (final e in _pendientes.value) {
      final p = e.proximoIntentoUtc;
      if (p == null || e.usuarioId != _usuario) continue;
      if (siguiente == null || p.isBefore(siguiente)) siguiente = p;
    }
    if (siguiente == null) return;
    final espera = siguiente.difference(_ahora().toUtc());
    // Nunca antes de [esperaBase]: lo que la pasada dejó sin intentar no puede
    // convertir esto en un bucle.
    _temporizador = _programar(
      espera < esperaBase ? esperaBase : espera,
      () => unawaited(procesar()),
    );
  }

  /// `false` si no quedó guardada. No lanza. Nunca escribe sin haber leído.
  Future<bool> _guardar() async {
    if (!_cargada) return false;
    try {
      return await almacen.escribir(
        clavePendientes,
        jsonEncode([for (final e in _pendientes.value) e.toJson()]),
      );
    } catch (e) {
      debugPrint('ColaLecturas: no se pudo guardar la cola: $e');
      return false;
    }
  }

  void dispose() {
    _temporizador?.cancel();
    _pendientes.dispose();
  }
}
