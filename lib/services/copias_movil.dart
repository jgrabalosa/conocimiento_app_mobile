import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/biblioteca.dart';
import '../models/pildora.dart';
import '../models/recuerdo.dart';
import 'api_conocimiento.dart';
import 'cola_lecturas.dart' show Programador;

/// Dónde se guardan las copias: textos por su nombre. En la app,
/// [FicherosDelMovil]; en los tests, uno en memoria.
abstract interface class AlmacenCopias {
  Future<List<String>> nombres();
  Future<String?> leer(String nombre);
  Future<void> escribir(String nombre, String texto);
  Future<void> borrar(String nombre);
}

/// [AlmacenCopias] en una carpeta propia de la app. No en `SharedPreferences`:
/// una píldora con sus animaciones puede pesar cientos de KB.
class FicherosDelMovil implements AlmacenCopias {
  const FicherosDelMovil();

  Future<Directory> get _carpeta async => Directory(
    '${(await getApplicationSupportDirectory()).path}/sin_conexion',
  ).create(recursive: true);

  @override
  Future<List<String>> nombres() async => [
    await for (final f in (await _carpeta).list())
      if (f is File) f.uri.pathSegments.last,
  ];

  @override
  Future<String?> leer(String nombre) async {
    final f = File('${(await _carpeta).path}/$nombre');
    return await f.exists() ? f.readAsString() : null;
  }

  /// En otro fichero y luego se le cambia el nombre: si se corta a medias, no
  /// queda una copia rota.
  @override
  Future<void> escribir(String nombre, String texto) async {
    final carpeta = (await _carpeta).path;
    final f = File('$carpeta/$nombre.tmp');
    await f.writeAsString(texto, flush: true);
    await f.rename('$carpeta/$nombre');
  }

  @override
  Future<void> borrar(String nombre) async {
    final f = File('${(await _carpeta).path}/$nombre');
    if (await f.exists()) await f.delete();
  }
}

/// Lo que se puede leer sin conexión: la última Biblioteca que se vio y, enteras,
/// las píldoras que se tienen por leer (el audio, no).
///
/// Manda el servidor, pero no se le espera con lo guardado delante (P11, D-157):
/// la Biblioteca sale de la copia mientras llega la suya, y una píldora guardada,
/// si él tarda más de [ventaja].
/// Nunca rompe lo que se está haciendo: si no se puede guardar, se sigue.
class CopiasMovil {
  CopiasMovil({
    required this.api,
    required this.usuarioActual,
    this.almacen = const FicherosDelMovil(),
    Programador? programar,
  }) : _programar = programar ?? Timer.new;

  final ApiConocimiento api;
  final Future<int?> Function() usuarioActual;
  final AlmacenCopias almacen;

  /// Lo que se espera al servidor antes de abrir la copia de una píldora.
  static const Duration ventaja = Duration(milliseconds: 1500);

  /// Cuántas píldoras como mucho: las que se pusieron por leer las últimas.
  static const int tope = 30;

  final Programador _programar;
  Timer? _temporizador;

  /// Lo que se espera tras un cambio antes de volver a leer la Biblioteca: en
  /// Match se deciden varias seguidas y con una lectura basta.
  static const Duration espera = Duration(seconds: 10);

  /// Lo que se guarda, de uno en uno.
  Future<void>? _turno;

  static String _nombreBiblioteca(int usuario) => 'u${usuario}_biblioteca.json';
  static String _nombrePildora(int usuario, int id, int version) =>
      'u${usuario}_p${id}_v$version.json';

  /// De un nombre, su píldora y su versión; `null` si no es una píldora de
  /// [usuario].
  static ({int id, int version})? _pildoraDe(String nombre, int usuario) {
    final m = RegExp(
      '^u${usuario}_p(\\d+)_v(\\d+)\\.json\$',
    ).firstMatch(nombre);
    if (m == null) return null;
    return (id: int.parse(m[1]!), version: int.parse(m[2]!));
  }

  /// La Biblioteca del servidor o, si no se llega a él, la última que se vio.
  /// Con la del servidor, de paso, se ponen al día las copias.
  Future<({Biblioteca biblioteca, bool deCopia})> biblioteca() async {
    try {
      final (:valor, :json) = await api.biblioteca();
      _soltar();
      unawaited(_enTurno((usuario) => _ponerAlDia(usuario, valor, json)));
      return (biblioteca: valor, deCopia: false);
    } catch (e) {
      if (!esSinRed(e)) rethrow;
      final copia = await ultimaBiblioteca();
      if (copia == null) rethrow;
      return (biblioteca: copia, deCopia: true);
    }
  }

  /// La última Biblioteca que se vio, sin preguntar a nadie; `null` si no hay.
  Future<Biblioteca?> ultimaBiblioteca() =>
      _leer(_nombreBiblioteca, Biblioteca.fromJson);

  /// La píldora del servidor o, si no se llega a él o tarda más de [ventaja], su
  /// copia. Una sin leer se guarda; una que ya no está, se borra.
  Future<PildoraCompleta> pildora(int id) {
    final delServidor = _pildoraDelServidor(id);
    return delServidor.timeout(
      ventaja,
      onTimeout: () async => await _copiaDe(id) ?? await delServidor,
    );
  }

  Future<PildoraCompleta> _pildoraDelServidor(int id) async {
    try {
      final (:valor, :json) = await api.pildora(id);
      if (!valor.leida) {
        unawaited(_enTurno((usuario) => _guardar(usuario, id, valor, json)));
      }
      return valor;
    } catch (e) {
      if (e case ErrorConocimiento(codigo: 404)) {
        unawaited(_enTurno((usuario) => _borrar(usuario, {id})));
      }
      if (!esSinRed(e)) rethrow;
      final copia = await _copiaDe(id);
      if (copia == null) rethrow;
      return copia;
    }
  }

  /// Los ids de las que se pueden leer sin conexión.
  Future<Set<int>> guardadas() async {
    try {
      final usuario = await usuarioActual();
      if (usuario == null) return const {};
      return {
        for (final n in await almacen.nombres()) ?_pildoraDe(n, usuario)?.id,
      };
    } catch (e) {
      debugPrint('Copias: no se pudieron mirar: $e');
      return const {};
    }
  }

  static String _nombreRecuerdo(int usuario) => 'u${usuario}_recuerdo.json';

  /// Apunta la idea de [p], recién leída, para preguntar por ella otro día.
  /// Solo se guarda la última. Sin una idea final, nada.
  Future<void> apuntarRecuerdo(PildoraCompleta p, DateTime ahora) async {
    final recuerdo = Recuerdo.de(p, ahora);
    if (recuerdo == null) return;
    await _enTurno(
      (usuario) => almacen.escribir(
        _nombreRecuerdo(usuario),
        jsonEncode(recuerdo.aJson()),
      ),
    );
  }

  /// La idea por la que toca preguntar hoy, o `null`.
  Future<Recuerdo?> recuerdoDeHoy(DateTime ahora) async {
    final r = await _leer(_nombreRecuerdo, Recuerdo.deJson);
    return r != null && r.toca(ahora) ? r : null;
  }

  /// Ya se ha preguntado: no vuelve a salir.
  Future<void> olvidarRecuerdo() =>
      _enTurno((usuario) => almacen.borrar(_nombreRecuerdo(usuario)));

  /// Ha cambiado lo que tiene por leer: en un momento se ponen al día las
  /// copias, si antes no lo hace la propia Biblioteca.
  void hayCambios() {
    _temporizador?.cancel();
    _temporizador = _programar(espera, () => unawaited(ponerAlDia()));
  }

  /// La app deja de verse: si había algo a la espera, ya.
  void alEsconderse() {
    if (_temporizador != null) unawaited(ponerAlDia());
  }

  void _soltar() {
    _temporizador?.cancel();
    _temporizador = null;
  }

  /// Vuelve a leer la Biblioteca y baja lo que falte. Sin red, nada.
  Future<void> ponerAlDia() async {
    _soltar();
    try {
      final (:valor, :json) = await api.biblioteca();
      await _enTurno((usuario) => _ponerAlDia(usuario, valor, json));
    } catch (e) {
      debugPrint('Copias: no se pusieron al día: $e');
    }
  }

  /// Borra lo de los demás usuarios de este móvil; sin [salvo], todo.
  Future<void> borrarTodo({int? salvo}) {
    if (salvo == null) _soltar();
    final hecho = (_turno ?? Future.value()).then((_) async {
      try {
        for (final n in await almacen.nombres()) {
          if (salvo == null || !n.startsWith('u${salvo}_')) {
            await almacen.borrar(n);
          }
        }
      } catch (e) {
        debugPrint('Copias: no se pudieron borrar: $e');
      }
    });
    return _turno = hecho;
  }

  /// Detrás de lo que ya se esté guardando, y sin lanzar nunca.
  Future<void> _enTurno(Future<void> Function(int usuario) accion) {
    final hecho = (_turno ?? Future.value()).then((_) async {
      try {
        final usuario = await usuarioActual();
        if (usuario != null) await accion(usuario);
      } catch (e) {
        debugPrint('Copias: no se pudo guardar: $e');
      }
    });
    return _turno = hecho;
  }

  /// Guarda la Biblioteca y deja las copias justas: fuera las que ya no están
  /// por leer o tienen una versión vieja, y dentro las que falten.
  Future<void> _ponerAlDia(int usuario, Biblioteca b, String json) async {
    await almacen.escribir(_nombreBiblioteca(usuario), json);
    final quiere = <int, int>{
      for (final p in b.porLeerConTema.take(tope)) p.celda.id: p.celda.version,
    };
    final tiene = <int>{};
    for (final n in await almacen.nombres()) {
      final p = _pildoraDe(n, usuario);
      if (p == null) continue;
      if (quiere[p.id] == p.version) {
        tiene.add(p.id);
      } else {
        await almacen.borrar(n);
      }
    }
    for (final id in quiere.keys) {
      if (tiene.contains(id)) continue;
      // Ha salido de la cuenta mientras tanto: ya no se pide ni se guarda nada.
      if (await usuarioActual() != usuario) return;
      try {
        final (:valor, :json) = await api.pildora(id);
        if (await usuarioActual() != usuario) return;
        if (!valor.leida) await _guardar(usuario, id, valor, json);
      } catch (e) {
        // Sin red no se sigue: las demás fallarían igual.
        if (esSinRed(e)) return;
      }
    }
  }

  Future<void> _guardar(
    int usuario,
    int id,
    PildoraCompleta p,
    String json,
  ) async {
    final nombre = _nombrePildora(usuario, id, p.resumen.version);
    await almacen.escribir(nombre, json);
    await _borrar(usuario, {id}, salvo: nombre);
  }

  Future<void> _borrar(int usuario, Set<int> ids, {String? salvo}) async {
    for (final n in await almacen.nombres()) {
      if (n != salvo && ids.contains(_pildoraDe(n, usuario)?.id)) {
        await almacen.borrar(n);
      }
    }
  }

  Future<PildoraCompleta?> _copiaDe(int id) async {
    try {
      final usuario = await usuarioActual();
      if (usuario == null) return null;
      for (final n in await almacen.nombres()) {
        if (_pildoraDe(n, usuario)?.id != id) continue;
        return _entender(await almacen.leer(n), PildoraCompleta.fromJson);
      }
    } catch (e) {
      debugPrint('Copias: no se pudo leer: $e');
    }
    return null;
  }

  Future<T?> _leer<T>(
    String Function(int usuario) nombre,
    T Function(Object? json) lector,
  ) async {
    try {
      final usuario = await usuarioActual();
      if (usuario == null) return null;
      return _entender(await almacen.leer(nombre(usuario)), lector);
    } catch (e) {
      debugPrint('Copias: no se pudo leer: $e');
      return null;
    }
  }

  /// `null` si no hay texto o está roto.
  static T? _entender<T>(String? texto, T Function(Object? json) lector) {
    if (texto == null) return null;
    try {
      return lector(jsonDecode(texto));
    } catch (_) {
      return null;
    }
  }
}
