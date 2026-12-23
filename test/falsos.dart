import 'dart:async';

import 'package:conocimiento_app_mobile/models/aviso.dart';
import 'package:conocimiento_app_mobile/models/biblioteca.dart';
import 'package:conocimiento_app_mobile/models/categoria_conocimiento.dart';
import 'package:conocimiento_app_mobile/models/hoy.dart';
import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/models/match.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/premio.dart';
import 'package:conocimiento_app_mobile/models/preferencia_categoria.dart';
import 'package:conocimiento_app_mobile/models/primera_pildora.dart';
import 'package:conocimiento_app_mobile/models/reto.dart';
import 'package:conocimiento_app_mobile/models/ruta.dart';
import 'package:conocimiento_app_mobile/models/siguiente_match.dart';
import 'package:conocimiento_app_mobile/models/temas.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/cola_lecturas.dart';
import 'package:conocimiento_app_mobile/services/copias_movil.dart';
import 'package:conocimiento_app_mobile/services/reproductor_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

/// Un almacén en memoria que puede fallar al leer o al escribir.
class ReproductorFalso implements ReproductorAudio {
  final ValueNotifier<EstadoReproductor> _estado = ValueNotifier(
    const EstadoReproductor(),
  );
  final StreamController<void> _fin = StreamController.broadcast(sync: true);
  final List<String> llamadas = [];

  void poner(EstadoReproductor e) => _estado.value = e;

  void acabar() {
    poner(_estado.value.copia(sonando: false, posicion: Duration.zero));
    _fin.add(null);
  }

  @override
  ValueListenable<EstadoReproductor> get estado => _estado;
  @override
  Stream<void> get terminados => _fin.stream;
  @override
  Future<void> reproducir(String url) async {
    llamadas.add('reproducir $url');
    poner(_estado.value.copia(sonando: true, fallo: false));
  }

  @override
  Future<void> pausar() async {
    llamadas.add('pausar');
    poner(_estado.value.copia(sonando: false));
  }

  @override
  Future<void> saltarA(Duration posicion) async {
    llamadas.add('saltarA ${posicion.inSeconds}');
    poner(_estado.value.copia(posicion: posicion));
  }

  @override
  Future<void> cambiarVelocidad(double velocidad) async {
    llamadas.add('velocidad $velocidad');
    poner(_estado.value.copia(velocidad: velocidad));
  }

  @override
  Future<void> cerrar() async => llamadas.add('cerrar');
}

class AlmacenFalso implements AlmacenCola {
  final Map<String, String> datos = {};
  int lecturasQueFallan = 0;
  bool escrituraDevuelve = true;
  bool escrituraLanza = false;

  @override
  Future<String?> leer(String clave) async {
    if (lecturasQueFallan > 0) {
      lecturasQueFallan--;
      throw StateError('disco ilegible');
    }
    return datos[clave];
  }

  @override
  Future<bool> escribir(String clave, String valor) async {
    if (escrituraLanza) throw StateError('disco lleno');
    if (!escrituraDevuelve) return false;
    datos[clave] = valor;
    return true;
  }
}

/// Los ficheros del móvil, en memoria. Con [falla], ni se leen ni se escriben.
class CopiasFalsas implements AlmacenCopias {
  final Map<String, String> datos = {};
  bool falla = false;

  void _mirar() {
    if (falla) throw StateError('disco lleno');
  }

  @override
  Future<List<String>> nombres() async {
    _mirar();
    return datos.keys.toList();
  }

  @override
  Future<String?> leer(String nombre) async {
    _mirar();
    return datos[nombre];
  }

  @override
  Future<void> escribir(String nombre, String texto) async {
    _mirar();
    datos[nombre] = texto;
  }

  @override
  Future<void> borrar(String nombre) async {
    _mirar();
    datos.remove(nombre);
  }
}

/// Apunta lo que se programa; no corre solo.
class ProgramadorFalso {
  final List<Duration> esperas = [];
  final List<void Function()> acciones = [];

  Timer call(Duration espera, void Function() accion) {
    esperas.add(espera);
    acciones.add(accion);
    return _TimerQuieto();
  }
}

class _TimerQuieto implements Timer {
  bool _activo = true;
  @override
  void cancel() => _activo = false;
  @override
  bool get isActive => _activo;
  @override
  int get tick => 0;
}

/// Sin red: lo que lanzan los métodos cuando el móvil no llega al servidor.
const sinRed = ApiException(TipoErrorApi.sinConexion);

/// Un error del backend con su motivo (409 por defecto).
ErrorConocimiento errorApi(
  MotivoError motivo, {
  int codigo = 409,
  int? pendientes,
  int? limite,
  int? faltan,
}) => ErrorConocimiento(
  motivo,
  codigo: codigo,
  pendientes: pendientes,
  limite: limite,
  faltan: faltan,
);

/// La API de los tests: responde con lo que se le deje en los campos, apunta
/// lo que recibe y lanza lo que haya en [errores] (por nombre de método).
class ApiFalsa implements ApiConocimiento {
  TemasUsuario temasDados = const TemasUsuario();

  /// Lo que se apagó en cada `guardarTemas`.
  final List<Set<int>> temasGuardados = [];

  /// Lo que da `match()`: las que no estén en `excluir`, de [porLote] en
  /// [porLote]. Decidir una la quita; deshacer la devuelve al principio.
  List<TarjetaMatch> tarjetasDadas = [];
  final List<TarjetaMatch> _apartadas = [];
  int porLote = 5;

  /// El de `match()` cuando no queda ninguna.
  FinMatch finDado = FinMatch.todoLeido;
  int porLeerDadas = 0;
  bool hayMasDado = false;
  Biblioteca bibliotecaDada = const Biblioteca();

  /// El texto con el que llega, que es lo que se guarda en el móvil.
  String bibliotecaJson = '{}';

  List<CategoriaConocimiento> categoriasDadas = [];
  List<PreferenciaCategoria> preferenciasDadas = [];
  Hoy hoyDado = const Hoy();

  /// Un id que no está lanza un 404.
  Map<int, PildoraCompleta> pildorasDadas = {};
  Bandeja bandejaDada = const Bandeja();
  RespuestaReto? respuestaDada;
  List<RutaResumen> rutasDadas = [];
  RutaDetalle? rutaDada;
  List<PildoraResumen> matchDados = [];
  List<PildoraResumen> colaDada = [];

  /// Con `false`, `quitarDeCola` no cambia `colaDada` (la fila sigue en la
  /// siguiente recarga, como si el servidor tardara).
  bool quitarSaca = true;

  /// El dibujo de portada por id de píldora, para `siguienteMatch()`.
  Map<int, String> portadasMatch = {};
  List<PildoraResumen> coleccionDada = [];
  AvisoDiario avisoDado = const AvisoDiario();

  /// Por nombre de método: si hay, el método lanza eso.
  final Map<String, Object> errores = {};

  /// El método y sus argumentos separados por espacios; `null` es `-`.
  final List<String> llamadas = [];
  final List<PeticionLectura> lecturas = [];

  /// Se gastan en orden; agotados, una lectura aceptada con premio.
  final List<ResultadoEnvioLectura> envios = [];
  final List<({int retoId, String clave, int opcion})> respuestas = [];

  /// Se gastan en orden, antes que `respuestaDada`.
  final List<RespuestaReto> respuestasEnOrden = [];
  final List<List<PreferenciaCategoria>> preferenciasGuardadas = [];
  final List<AvisoDiario> avisosGuardados = [];

  Future<void> _entrar(String metodo, [List<Object?> args = const []]) async {
    llamadas.add([metodo, ...args.map((a) => a ?? '-')].join(' '));
    final error = errores[metodo];
    if (error != null) throw error;
  }

  @override
  Future<TemasUsuario> temas() async {
    await _entrar('temas');
    return temasDados;
  }

  @override
  Future<TemasUsuario> guardarTemas(Set<int> apagados) async {
    await _entrar('guardarTemas', [apagados.join(',')]);
    temasGuardados.add(apagados);
    return temasDados = TemasUsuario(
      retosActivos: temasDados.retosActivos,
      temas: [
        for (final t in temasDados.temas)
          Tema(
            id: t.id,
            codigo: t.codigo,
            nombre: t.nombre,
            color: t.color,
            subtemas: [
              for (final s in t.subtemas)
                Subtema(cuenta: s.cuenta, elegido: !apagados.contains(s.id)),
            ],
          ),
      ],
    );
  }

  @override
  Future<LoteMatch> match({int? subtemaId, Set<int> excluir = const {}}) async {
    await _entrar('match', [subtemaId, excluir.join(',')]);
    final quedan = [
      for (final t in tarjetasDadas)
        if (subtemaId == null || t.subtema?.id == subtemaId) t,
    ];
    return LoteMatch(
      tarjetas: quedan
          .where((t) => !excluir.contains(t.id))
          .take(porLote)
          .toList(),
      fin: quedan.isEmpty ? finDado : null,
      porLeer: porLeerDadas,
      hayMas: hayMasDado,
    );
  }

  void _quitar(int id, {required bool apartada}) {
    final t = tarjetasDadas.where((t) => t.id == id).firstOrNull;
    if (t == null) return;
    tarjetasDadas = [...tarjetasDadas]..remove(t);
    if (apartada) _apartadas.add(t);
  }

  @override
  Future<void> deshacerDescarte(int id) async {
    await _entrar('deshacerDescarte', [id]);
    final t = _apartadas.where((t) => t.id == id).firstOrNull;
    if (t == null) return;
    _apartadas.remove(t);
    tarjetasDadas = [t, ...tarjetasDadas];
  }

  @override
  Future<Leido<Biblioteca>> biblioteca() async {
    await _entrar('biblioteca');
    return (valor: bibliotecaDada, json: bibliotecaJson);
  }

  @override
  Future<List<CategoriaConocimiento>> categorias() async {
    await _entrar('categorias');
    return categoriasDadas;
  }

  @override
  Future<List<PreferenciaCategoria>> preferencias() async {
    await _entrar('preferencias');
    return preferenciasDadas;
  }

  @override
  Future<List<PreferenciaCategoria>> guardarPreferencias(
    List<PreferenciaCategoria> nuevas,
  ) async {
    await _entrar('guardarPreferencias');
    preferenciasGuardadas.add(nuevas);
    preferenciasDadas = nuevas;
    return nuevas;
  }

  @override
  Future<Hoy> hoy() async {
    await _entrar('hoy');
    return hoyDado;
  }

  @override
  Future<Leido<PildoraCompleta>> pildora(int id) async {
    await _entrar('pildora', [id]);
    final p = pildorasDadas[id];
    if (p == null) throw errorApi(MotivoError.otro, codigo: 404);
    return (valor: p, json: '{"id":$id,"titulo":"Copia $id"}');
  }

  @override
  Future<ResultadoEnvioLectura> enviarLectura(PeticionLectura peticion) async {
    llamadas.add('enviarLectura ${peticion.pildoraId}');
    lecturas.add(peticion);
    if (envios.isNotEmpty) return envios.removeAt(0);
    return const LecturaAceptada(
      ResultadoLectura(
        premio: Premio(monedas: 5, xp: 1),
        retosProgramados: 2,
        estado: EstadoPildora.faltaReto,
      ),
      nueva: true,
    );
  }

  @override
  Future<Bandeja> bandeja() async {
    await _entrar('bandeja');
    return bandejaDada;
  }

  @override
  Future<RespuestaReto> responder(
    int retoId, {
    required String clave,
    required int opcion,
  }) async {
    respuestas.add((retoId: retoId, clave: clave, opcion: opcion));
    await _entrar('responder', [retoId, opcion]);
    if (respuestasEnOrden.isNotEmpty) return respuestasEnOrden.removeAt(0);
    return respuestaDada ??
        RespuestaReto(
          acierto: opcion == 1,
          correcta: 1,
          premio: const Premio(monedas: 5, xp: 1),
          vuelveEnDias: 3,
        );
  }

  @override
  Future<List<RutaResumen>> rutas({int? ramaId}) async {
    await _entrar('rutas', [ramaId]);
    return rutasDadas;
  }

  @override
  Future<RutaDetalle> ruta(int id) async {
    await _entrar('ruta', [id]);
    final r = rutaDada;
    if (r == null) throw errorApi(MotivoError.otro, codigo: 404);
    return r;
  }

  @override
  Future<SiguienteMatch> siguienteMatch() async {
    await _entrar('siguienteMatch');
    return matchDados.isEmpty
        ? const SiguienteMatch()
        : SiguienteMatch(
            pildora: matchDados.first,
            hayContenido: true,
            portadaSvg: portadasMatch[matchDados.first.id],
          );
  }

  /// Lo que devuelve `primeras()`.
  List<PrimeraPildora> primerasDadas = [];

  @override
  Future<List<PrimeraPildora>> primeras() async {
    await _entrar('primeras');
    return primerasDadas;
  }

  @override
  Future<void> ponerEnCola(int id) async {
    await _entrar('ponerEnCola', [id]);
    _quitar(id, apartada: false);
    matchDados.removeWhere((p) => p.id == id);
  }

  @override
  Future<void> quitarDeCola(int id) async {
    await _entrar('quitarDeCola', [id]);
    if (quitarSaca) {
      colaDada = [
        for (final p in colaDada)
          if (p.id != id) p,
      ];
    }
  }

  @override
  Future<List<PildoraResumen>> cola() async {
    await _entrar('cola');
    return colaDada;
  }

  @override
  Future<void> descartar(int id) async {
    await _entrar('descartar', [id]);
    _quitar(id, apartada: true);
    matchDados.removeWhere((p) => p.id == id);
  }

  @override
  Future<void> guardar(int id, bool guardar) async {
    await _entrar('guardar', [id, guardar]);
  }

  @override
  Future<void> valorar(int id, int puntuacion, {String? nota}) async {
    await _entrar('valorar', [id, puntuacion, nota]);
  }

  @override
  Future<List<PildoraResumen>> coleccion({
    int? categoriaId,
    EstadoColeccion? estado,
  }) async {
    await _entrar('coleccion', [categoriaId, estado?.name]);
    return coleccionDada;
  }

  @override
  Future<AvisoDiario> aviso() async {
    await _entrar('aviso');
    return avisoDado;
  }

  @override
  Future<AvisoDiario> guardarAviso(AvisoDiario aviso) async {
    await _entrar('guardarAviso');
    avisosGuardados.add(aviso);
    avisoDado = aviso;
    return aviso;
  }
}
