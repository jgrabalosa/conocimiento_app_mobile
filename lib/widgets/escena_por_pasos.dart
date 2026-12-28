import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../l10n/app_localizations.dart';
import '../models/guion_dibujo.dart';
import '../models/ritmo_paso.dart';
import '../theme/color_rama.dart';
import 'visual_animado.dart';

/// El dibujo de una tarjeta que se cuenta toque a toque: enseña el tramo de
/// [paso] y se para al acabarlo. En el paso del juego, tocar una zona salta a
/// otro tramo de la misma animación, y arrastrar elige el fotograma.
class EscenaPorPasos extends StatefulWidget {
  const EscenaPorPasos({
    super.key,
    required this.composicion,
    required this.guion,
    required this.paso,
    required this.colores,
    required this.ritmo,
    this.entero = false,
    this.activa = true,
    this.alSeguir,
    this.alJugar,
  });

  final LottieComposition composicion;
  final GuionDibujo guion;

  /// El que se cuenta, desde 0.
  final int paso;

  /// El de la frase de este paso.
  final RitmoPaso ritmo;

  /// El paso, ya acabado: es lo que se ve al volver atrás.
  final bool entero;

  /// Es la tarjeta que se está viendo. Con `false` no se mueve nada.
  final bool activa;
  final ColoresDibujo colores;

  /// Un toque que no es del juego.
  final VoidCallback? alSeguir;

  /// Se ha tocado el juego por primera vez en este paso.
  final VoidCallback? alJugar;

  @override
  State<EscenaPorPasos> createState() => _EscenaPorPasosState();
}

class _EscenaPorPasosState extends State<EscenaPorPasos>
    with TickerProviderStateMixin {
  /// Por dónde va la animación entera, de 0 a 1.
  late final AnimationController _reloj = AnimationController(vsync: this)
    ..addStatusListener(_alParar);

  /// Lo que se veía antes de un salto, que se deshace encima de lo nuevo.
  late final AnimationController _velo =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 240),
      )..addStatusListener((e) {
        if (e == AnimationStatus.completed) setState(() => _antes = null);
      });
  double? _antes;

  /// El dedo que enseña una vez cómo se arrastra.
  late final AnimationController _muestra = AnimationController(
    vsync: this,
    duration: _tiempoMuestra,
  )..addListener(_moverMuestra);
  static const _tiempoMuestra = Duration(milliseconds: 2950);

  /// El tramo que se está muestra.
  late Tramo _tramo;
  bool _jugado = false;
  bool _reducir = false;

  /// Mientras se empieza a leer la frase, el dibujo se queda como estaba.
  Timer? _espera;

  /// La posición del dedo en el arrastre, de 0 a 1.
  double _dedo = 0;

  JuegoDibujo? get _juego {
    final j = widget.guion.juego;
    return j != null && j.paso == widget.paso ? j : null;
  }

  @override
  void initState() {
    super.initState();
    _tramo = widget.guion.pasos[widget.paso];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reducir = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final primera = _reloj.duration == null;
    _reloj.duration ??= widget.composicion.duration;
    if (primera || reducir != _reducir) {
      _reducir = reducir;
      _contar(seguido: true);
    }
  }

  @override
  void didUpdateWidget(EscenaPorPasos anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.composicion != widget.composicion) {
      _reloj.duration = widget.composicion.duration;
      _contar(seguido: true);
    } else if (anterior.paso != widget.paso ||
        anterior.entero != widget.entero) {
      _contar();
    } else if (anterior.activa != widget.activa) {
      // Al llegar a la tarjeta, empieza; al irse, se queda donde esté.
      if (widget.activa) {
        _contar(seguido: true);
      } else {
        _parar();
      }
    }
  }

  @override
  void dispose() {
    _espera?.cancel();
    _reloj.dispose();
    _velo.dispose();
    _muestra.dispose();
    super.dispose();
  }

  /// Un fotograma, en la escala de `_reloj`.
  double _valor(double fotograma) {
    final c = widget.composicion;
    return ((fotograma - c.startFrame) / c.durationFrames).clamp(0.0, 1.0);
  }

  void _parar() {
    _espera?.cancel();
    _reloj.stop();
    _muestra.stop();
    _muestra.value = 0;
  }

  /// Cuenta el paso desde el principio o, con «reducir movimiento» o ya visto,
  /// enseña cómo acaba. Con [seguido] no hay nada antes que deshacer.
  void _contar({bool seguido = false}) {
    // Si el de antes no había terminado, se acaba: a medias no se entiende.
    final aMedias =
        !seguido &&
        ((_espera?.isActive ?? false) ||
            _reloj.isAnimating && _reloj.value < _valor(_tramo.hasta));
    _parar();
    if (aMedias) _pasarA(_valor(_tramo.hasta));
    _jugado = false;
    _dedo = _juego?.dedo?.en ?? 0;
    final paso = widget.guion.pasos[widget.paso];
    if (widget.entero || _reducir) {
      _tramo = paso;
      _quitarVelo();
      _reloj.value = _valor(paso.hasta);
      _repetir();
    } else if (widget.activa) {
      _tramo = paso;
      if (seguido) {
        _quitarVelo();
        _reloj.value = _valor(paso.desde);
      }
      _espera = Timer(
        Duration(microseconds: (widget.ritmo.espera * 1e6).round()),
        () => _ir(paso, seguido: seguido, alRitmo: true),
      );
    } else {
      _tramo = paso;
      _quitarVelo();
      _reloj.value = _valor(paso.desde);
    }
  }

  /// Con [alRitmo] se frena lo que haga falta para que dé tiempo a leer la frase;
  /// lo que sale al tocar un juego va a su velocidad.
  void _ir(Tramo tramo, {bool seguido = false, bool alRitmo = false}) {
    _espera?.cancel();
    final c = widget.composicion;
    final desde = _valor(tramo.desde);
    final salto = (_reloj.value - desde).abs() * c.durationFrames > 3;
    _tramo = tramo;
    if (salto && !seguido) {
      _pasarA(desde);
    } else {
      _quitarVelo();
      _reloj.value = desde;
    }
    final dura = (tramo.hasta - tramo.desde) / c.frameRate;
    final velocidad = alRitmo ? widget.ritmo.velocidad(dura) : 1;
    _reloj.animateTo(
      _valor(tramo.hasta),
      duration: Duration(microseconds: (dura / velocidad * 1e6).round()),
    );
  }

  /// Salta a otro fotograma, y lo que se veía se deshace encima.
  void _pasarA(double valor) {
    _antes = _reloj.value;
    _reloj.value = valor;
    _velo.forward(from: 0);
  }

  void _quitarVelo() {
    _velo.stop();
    _antes = null;
  }

  void _alParar(AnimationStatus estado) {
    if (estado != AnimationStatus.completed || !widget.activa) return;
    if ((_reloj.value - _valor(_tramo.hasta)).abs() > 1e-6) return;
    _repetir();
    if (_juego?.dedo != null && !_jugado) _muestra.forward(from: 0);
  }

  /// Lo que se repite al acabar el tramo, si lleva algo.
  void _repetir() {
    final bucle = widget.guion.bucles[_tramo];
    if (bucle == null || _reducir || !widget.activa) return;
    _reloj.repeat(
      min: _valor(bucle.desde),
      max: _valor(bucle.hasta),
      period: Duration(
        microseconds:
            ((bucle.hasta - bucle.desde) / widget.composicion.frameRate * 1e6)
                .round(),
      ),
    );
  }

  // ── El juego ─────────────────────────────────────────────────────────────

  /// Un punto de la pantalla, en las medidas de la animación.
  Offset _enElDibujo(Offset p, Size lado) {
    final b = widget.composicion.bounds;
    return Offset(p.dx / lado.width * b.width, p.dy / lado.height * b.height);
  }

  void _apuntarJugado() {
    _muestra.stop();
    _muestra.value = 0;
    if (_jugado) return;
    _jugado = true;
    widget.alJugar?.call();
  }

  void _alTocar(Offset p, Size lado) {
    final juego = _juego;
    if (juego == null) return widget.alSeguir?.call();
    final donde = _enElDibujo(p, lado);
    for (final zona in juego.zonas) {
      if (zona.caja.contains(donde)) return _elegir(zona);
    }
    // Sin jugar, fallar por poco no se lleva la tarjeta. Y con lo elegido
    // recién empezado, un segundo toque tampoco.
    if (!_jugado || _recienEmpezado) return;
    widget.alSeguir?.call();
  }

  bool get _recienEmpezado {
    final pasado = _reloj.lastElapsedDuration;
    return _reloj.isAnimating &&
        pasado != null &&
        pasado < const Duration(milliseconds: 900);
  }

  void _elegir(ZonaJuego zona) {
    if (!widget.activa) return;
    _espera?.cancel();
    _apuntarJugado();
    if (_reducir) {
      setState(() => _tramo = zona.tramo);
      _reloj.value = _valor(zona.tramo.hasta);
    } else {
      setState(() => _ir(zona.tramo));
    }
  }

  void _llevar(double u, {bool muestra = false}) {
    final dedo = _juego?.dedo;
    if (dedo == null || !widget.activa) return;
    if (!muestra) _apuntarJugado();
    _espera?.cancel();
    _reloj.stop();
    _tramo = dedo.tramo;
    _dedo = u.clamp(0.0, 1.0);
    _reloj.value = _valor(
      dedo.tramo.desde + _dedo * (dedo.tramo.hasta - dedo.tramo.desde),
    );
  }

  void _arrastrar(Offset p, Size lado) {
    final dedo = _juego!.dedo!;
    _llevar((_enElDibujo(p, lado).dx - dedo.x0) / (dedo.x1 - dedo.x0));
  }

  bool _seCoge(Offset p, Size lado) {
    final dedo = _juego?.dedo;
    return dedo != null && widget.activa && _enElDibujo(p, lado).dy >= dedo.y0;
  }

  /// En qué punto de la muestra va el dedo, y cuánto se ve.
  ({double u, double opacidad, double escala}) _dedoDeMuestra(DedoJuego d) {
    final ms = _muestra.value * _tiempoMuestra.inMilliseconds - 300;
    if (ms < 350) {
      final v = math.max(0.0, ms) / 350;
      return (u: d.en, opacidad: v, escala: 1.4 - 0.4 * v);
    }
    if (ms < 2300) {
      final w = (ms - 350) / 1950;
      double suave(double x) => x * x * (3 - 2 * x);
      final v = w < .45
          ? suave(w / .45)
          : w < .58
          ? 1.0
          : 1 - suave((w - .58) / .42);
      return (u: d.en + (d.va - d.en) * v, opacidad: 1, escala: 1);
    }
    final v = ((ms - 2300) / 350).clamp(0.0, 1.0);
    return (u: d.en, opacidad: 1 - v, escala: 1 + 0.4 * v);
  }

  void _moverMuestra() {
    final dedo = _juego?.dedo;
    if (dedo == null) return;
    final ms = _muestra.value * _tiempoMuestra.inMilliseconds - 300;
    if (ms >= 350) _llevar(_dedoDeMuestra(dedo).u, muestra: true);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.composicion.bounds;
    final colores = tintarAnimacion(widget.colores);
    return AspectRatio(
      aspectRatio: b.width / b.height,
      child: LayoutBuilder(
        builder: (context, hueco) {
          final lado = hueco.biggest;
          return RawGestureDetector(
            gestures: {
              _Dedo: GestureRecognizerFactoryWithHandlers<_Dedo>(
                _Dedo.new,
                (r) => r
                  ..seCoge = ((p) => _seCoge(p, lado))
                  ..alMover = ((p) => _arrastrar(p, lado)),
              ),
            },
            excludeFromSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: (d) => _alTocar(d.localPosition, lado),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Semantics(
                    image: true,
                    label: AppLocalizations.of(context)!.pildoraVisual,
                    child: Lottie(
                      key: const ValueKey('escena_lottie'),
                      composition: widget.composicion,
                      controller: _reloj,
                      delegates: colores,
                      fit: BoxFit.contain,
                    ),
                  ),
                  if (_antes case final antes?)
                    ExcludeSemantics(
                      child: FadeTransition(
                        opacity: ReverseAnimation(_velo),
                        child: RawLottie(
                          composition: widget.composicion,
                          progress: antes,
                          delegates: colores,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  if (_juego case final juego?) ...[
                    ..._zonasLeidas(juego, lado),
                    if (juego.dedo case final dedo?) ...[
                      _dedoLeido(juego, dedo),
                      _muestraDelDedo(dedo, lado),
                    ],
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Las zonas para quien no ve el dibujo: un botón cada una, en su sitio.
  Iterable<Widget> _zonasLeidas(JuegoDibujo juego, Size lado) sync* {
    final b = widget.composicion.bounds;
    final (x, y) = (lado.width / b.width, lado.height / b.height);
    for (final zona in juego.zonas) {
      final nombre = zona.nombre;
      if (nombre == null) continue;
      yield Positioned.fromRect(
        rect: Rect.fromLTRB(
          zona.caja.left * x,
          zona.caja.top * y,
          zona.caja.right * x,
          zona.caja.bottom * y,
        ),
        child: Semantics(
          container: true,
          button: true,
          label: nombre,
          onTap: () => _elegir(zona),
          child: const SizedBox.expand(),
        ),
      );
    }
  }

  /// El arrastre, como una barra que se sube y se baja.
  Widget _dedoLeido(JuegoDibujo juego, DedoJuego dedo) {
    String tanto(double u) => '${(u.clamp(0.0, 1.0) * 100).round()} %';
    void mover(double cuanto) => setState(() => _llevar(_dedo + cuanto));
    return Semantics(
      container: true,
      slider: true,
      label: juego.dice,
      value: tanto(_dedo),
      increasedValue: tanto(_dedo + 0.1),
      decreasedValue: tanto(_dedo - 0.1),
      onIncrease: () => mover(0.1),
      onDecrease: () => mover(-0.1),
      child: const SizedBox.expand(),
    );
  }

  Widget _muestraDelDedo(DedoJuego dedo, Size lado) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _muestra,
      builder: (context, _) {
        if (!_muestra.isAnimating) return const SizedBox.shrink();
        final m = _dedoDeMuestra(dedo);
        final b = widget.composicion.bounds;
        final x = (dedo.x0 + m.u * (dedo.x1 - dedo.x0)) / b.width;
        return Align(
          alignment: Alignment(x * 2 - 1, dedo.y / b.height * 2 - 1),
          child: Opacity(
            opacity: m.opacidad,
            child: Transform.scale(
              scale: m.escala,
              child: DecoratedBox(
                key: const ValueKey('escena_dedo'),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.colores.texto.withValues(alpha: 0.35),
                  border: Border.all(color: widget.colores.texto, width: 2),
                ),
                child: const SizedBox.square(dimension: 40),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Un dedo que se coge al tocar, sin esperar a que se mueva: si esperara, el
/// arrastre de lado pasaría de tarjeta.
class _Dedo extends OneSequenceGestureRecognizer {
  bool Function(Offset p) seCoge = (_) => false;
  void Function(Offset p) alMover = (_) {};

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      seCoge(event.localPosition) && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
    alMover(event.localPosition);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) alMover(event.localPosition);
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'dedo de la escena';
}
