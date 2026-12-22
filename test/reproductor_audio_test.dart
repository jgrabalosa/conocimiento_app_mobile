import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:conocimiento_app_mobile/services/reproductor_audio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un `AudioPlayer` que solo apunta lo que se le pide, sin plugin ni red.
class AudioPlayerFalso implements AudioPlayer {
  final List<String> llamadas = [];
  final fin = StreamController<void>.broadcast();
  final duraciones = StreamController<Duration>.broadcast();
  final posiciones = StreamController<Duration>.broadcast();
  bool fallaAlCargar = false;
  Completer<void>? puerta;

  @override
  Stream<void> get onPlayerComplete => fin.stream;
  @override
  Stream<Duration> get onDurationChanged => duraciones.stream;
  @override
  Stream<Duration> get onPositionChanged => posiciones.stream;
  @override
  set positionUpdater(PositionUpdater? p) {}
  @override
  Future<Duration?> getCurrentPosition() async => null;
  @override
  Future<void> setAudioContext(AudioContext ctx) async {}
  @override
  Future<void> setReleaseMode(ReleaseMode m) async => llamadas.add(m.name);
  @override
  Future<void> setSource(Source s) async {
    await puerta?.future;
    if (fallaAlCargar) throw TimeoutException('sin red');
    llamadas.add('cargar ${(s as UrlSource).url}');
  }

  @override
  Future<void> resume() async => llamadas.add('resume');
  @override
  Future<void> pause() async => llamadas.add('pause');
  @override
  Future<void> seek(Duration p) async => llamadas.add('seek ${p.inSeconds}');
  @override
  Future<void> setPlaybackRate(double r) async => llamadas.add('ritmo $r');
  @override
  Future<void> dispose() async => llamadas.add('dispose');
  @override
  dynamic noSuchMethod(Invocation i) =>
      throw UnimplementedError('${i.memberName}');
}

const _url = 'https://ejemplo.test/audio.mp3';

Future<void> _soltar() => Future<void>.delayed(Duration.zero);

void main() {
  late AudioPlayerFalso a;
  late ReproductorAudioplayers r;

  setUp(() {
    a = AudioPlayerFalso();
    r = ReproductorAudioplayers(reproductor: a);
  });

  test('reproducir, pausar y reproducir carga una sola vez', () async {
    await r.reproducir(_url);
    expect(r.estado.value.sonando, isTrue);
    await r.pausar();
    expect(r.estado.value.sonando, isFalse);
    await r.reproducir(_url);
    expect(a.llamadas, [
      'stop',
      'cargar $_url',
      'ritmo 1.0',
      'resume',
      'pause',
      'resume',
    ]);
  });

  test('al acabar avisa una vez y vuelve al principio', () async {
    var avisos = 0;
    r.terminados.listen((_) => avisos++);
    await r.reproducir(_url);
    a.posiciones.add(const Duration(seconds: 9));
    await _soltar();
    expect(r.estado.value.posicion, const Duration(seconds: 9));
    a.fin.add(null);
    await _soltar();
    expect(avisos, 1);
    expect(r.estado.value.sonando, isFalse);
    expect(r.estado.value.posicion, Duration.zero);
  });

  test('pausar mientras carga no llega a sonar', () async {
    a.puerta = Completer<void>();
    final f = r.reproducir(_url);
    await _soltar();
    expect(r.estado.value.cargando, isTrue);
    await r.pausar();
    a.puerta!.complete();
    await f;
    expect(a.llamadas, isNot(contains('resume')));
    expect(r.estado.value.sonando, isFalse);
    expect(r.estado.value.cargando, isFalse);
  });

  test(
    'si falla al cargar, fallo, y el siguiente intento vuelve a cargar',
    () async {
      a.fallaAlCargar = true;
      await r.reproducir(_url);
      expect(r.estado.value.fallo, isTrue);
      expect(r.estado.value.cargando, isFalse);
      expect(r.estado.value.sonando, isFalse);
      a.fallaAlCargar = false;
      await r.reproducir(_url);
      expect(r.estado.value.fallo, isFalse);
      expect(r.estado.value.sonando, isTrue);
      expect(a.llamadas, contains('cargar $_url'));
    },
  );

  test('cerrar mientras carga ni suena ni lanza', () async {
    a.puerta = Completer<void>();
    final f = r.reproducir(_url);
    await _soltar();
    await r.cerrar();
    a.puerta!.complete();
    await f;
    expect(a.llamadas, isNot(contains('resume')));
    expect(a.llamadas.where((l) => l == 'dispose'), hasLength(1));
  });

  test(
    'un error a mitad es fallo y al reintentar sigue por donde iba',
    () async {
      await r.reproducir(_url);
      a.posiciones.add(const Duration(seconds: 42));
      await _soltar();
      a.duraciones.addError(StateError('se cortó'));
      await _soltar();
      expect(r.estado.value.fallo, isTrue);
      expect(r.estado.value.sonando, isFalse);
      a.llamadas.clear();
      await r.reproducir(_url);
      expect(a.llamadas, ['cargar $_url', 'ritmo 1.0', 'seek 42', 'resume']);
      expect(r.estado.value.fallo, isFalse);
    },
  );

  test('la velocidad pedida antes de cargar se aplica al cargar', () async {
    await r.cambiarVelocidad(1.5);
    expect(a.llamadas, isEmpty);
    await r.reproducir(_url);
    expect(a.llamadas, contains('ritmo 1.5'));
    expect(r.estado.value.velocidad, 1.5);
  });

  test('cerrar dos veces suelta una sola vez', () async {
    await r.reproducir(_url);
    await r.cerrar();
    await r.cerrar();
    expect(a.llamadas.where((l) => l == 'dispose'), hasLength(1));
  });
}
