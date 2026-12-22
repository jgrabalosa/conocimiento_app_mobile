import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Lo que la barra de «Escuchar» necesita saber del audio.
@immutable
class EstadoReproductor {
  const EstadoReproductor({
    this.cargando = false,
    this.sonando = false,
    this.fallo = false,
    this.posicion = Duration.zero,
    this.duracion = Duration.zero,
    this.velocidad = 1,
  });

  final bool cargando;
  final bool sonando;

  /// No se pudo cargar o se cortó (sin red, un fichero que no está…).
  final bool fallo;
  final Duration posicion;

  /// Cero mientras no se sabe.
  final Duration duracion;
  final double velocidad;

  EstadoReproductor copia({
    bool? cargando,
    bool? sonando,
    bool? fallo,
    Duration? posicion,
    Duration? duracion,
    double? velocidad,
  }) => EstadoReproductor(
    cargando: cargando ?? this.cargando,
    sonando: sonando ?? this.sonando,
    fallo: fallo ?? this.fallo,
    posicion: posicion ?? this.posicion,
    duracion: duracion ?? this.duracion,
    velocidad: velocidad ?? this.velocidad,
  );
}

/// El audio de una píldora. En la app, [ReproductorAudioplayers]; en los
/// tests, un falso. Ningún método lanza: un fallo sale en [estado].
abstract interface class ReproductorAudio {
  ValueListenable<EstadoReproductor> get estado;

  /// Avisa cada vez que el audio llega al final.
  Stream<void> get terminados;

  /// Suena [url]: la carga si hace falta y sigue por donde iba.
  Future<void> reproducir(String url);
  Future<void> pausar();
  Future<void> saltarA(Duration posicion);
  Future<void> cambiarVelocidad(double velocidad);

  /// Calla y suelta el reproductor. Después ya no sirve.
  Future<void> cerrar();
}

/// El de verdad. Pide el foco del audio: la música de otra app calla mientras
/// suena la píldora. Solo en primer plano (la barra lo pausa al salir).
class ReproductorAudioplayers implements ReproductorAudio {
  ReproductorAudioplayers({AudioPlayer? reproductor})
    : _reproductor = reproductor ?? AudioPlayer();

  final AudioPlayer _reproductor;
  final ValueNotifier<EstadoReproductor> _estado = ValueNotifier(
    const EstadoReproductor(),
  );
  final StreamController<void> _terminados = StreamController.broadcast();
  final List<StreamSubscription<Object?>> _escuchas = [];

  /// Lo que hay cargado, o `null`.
  String? _url;
  bool _preparado = false;
  bool _cerrado = false;

  /// Lo último que pidió la persona: si pausa mientras carga, no arranca.
  bool _quiereSonar = false;

  @override
  ValueListenable<EstadoReproductor> get estado => _estado;

  @override
  Stream<void> get terminados => _terminados.stream;

  void _poner(EstadoReproductor nuevo) {
    if (!_cerrado) _estado.value = nuevo;
  }

  Future<void> _preparar() async {
    if (_preparado) return;
    _preparado = true;
    // Cuatro veces por segundo basta; por defecto pregunta en cada fotograma.
    _reproductor.positionUpdater = TimerPositionUpdater(
      getPosition: _reproductor.getCurrentPosition,
      interval: const Duration(milliseconds: 250),
    );
    _escuchas
      ..add(
        _reproductor.onDurationChanged.listen(
          (d) => _poner(_estado.value.copia(duracion: d)),
          onError: _alFallar,
        ),
      )
      ..add(
        _reproductor.onPositionChanged.listen(
          (p) => _poner(_estado.value.copia(posicion: p)),
          onError: _alFallar,
        ),
      )
      ..add(
        _reproductor.onPlayerComplete.listen(
          (_) => _alTerminar(),
          onError: _alFallar,
        ),
      );
    await _reproductor.setAudioContext(AudioContextConfig().build());
    // Al acabar se queda cargado: «reproducir» vuelve a empezar.
    await _reproductor.setReleaseMode(ReleaseMode.stop);
  }

  void _alTerminar() {
    _quiereSonar = false;
    _poner(_estado.value.copia(sonando: false, posicion: Duration.zero));
    if (!_cerrado) _terminados.add(null);
  }

  void _alFallar(Object error) {
    debugPrint('Reproductor: $error');
    _url = null;
    _quiereSonar = false;
    _poner(_estado.value.copia(cargando: false, sonando: false, fallo: true));
  }

  @override
  Future<void> reproducir(String url) async {
    if (_cerrado) return;
    _quiereSonar = true;
    if (_estado.value.cargando) return;
    try {
      if (_url != url) {
        final desde = _estado.value.posicion;
        _poner(_estado.value.copia(cargando: true, fallo: false));
        await _preparar();
        await _reproductor.setSource(UrlSource(url));
        if (_cerrado) return;
        _url = url;
        await _reproductor.setPlaybackRate(_estado.value.velocidad);
        // Se cortó a medias: sigue por donde iba.
        if (desde > Duration.zero) await _reproductor.seek(desde);
        _poner(_estado.value.copia(cargando: false));
      }
      if (_cerrado || !_quiereSonar) return;
      await _reproductor.resume();
      _poner(_estado.value.copia(sonando: true, fallo: false));
    } catch (e) {
      _alFallar(e);
    }
  }

  @override
  Future<void> pausar() async {
    _quiereSonar = false;
    if (_cerrado || !_estado.value.sonando) return;
    _poner(_estado.value.copia(sonando: false));
    try {
      await _reproductor.pause();
    } catch (e) {
      _alFallar(e);
    }
  }

  @override
  Future<void> saltarA(Duration posicion) async {
    if (_cerrado || _url == null) return;
    _poner(_estado.value.copia(posicion: posicion));
    try {
      await _reproductor.seek(posicion);
    } catch (e) {
      // Un salto que no llega no para el audio.
      debugPrint('Reproductor: no se pudo saltar: $e');
    }
  }

  @override
  Future<void> cambiarVelocidad(double velocidad) async {
    _poner(_estado.value.copia(velocidad: velocidad));
    if (_cerrado || _url == null) return;
    try {
      await _reproductor.setPlaybackRate(velocidad);
    } catch (e) {
      debugPrint('Reproductor: no se pudo cambiar la velocidad: $e');
    }
  }

  @override
  Future<void> cerrar() async {
    if (_cerrado) return;
    _cerrado = true;
    for (final e in _escuchas) {
      unawaited(e.cancel());
    }
    unawaited(_terminados.close());
    try {
      await _reproductor.dispose();
    } catch (e) {
      debugPrint('Reproductor: no se pudo cerrar: $e');
    }
  }
}
