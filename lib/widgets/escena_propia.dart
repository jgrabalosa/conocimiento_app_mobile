import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:norday_conocimiento_dibujos/norday_conocimiento_dibujos.dart';

import '../l10n/app_localizations.dart';
import '../models/ritmo_paso.dart';

/// Los dibujos hechos con código que lleva una píldora, uno por nombre. Es el
/// mismo para todas sus tarjetas: lo que se hace en una puede salir en otra.
class DibujosDePildora {
  DibujosDePildora(this._fabricas);

  final Map<String, DibujoPropio Function()> _fabricas;
  final Map<String, DibujoCompartido?> _hechos = {};

  /// `null` si esta versión de la app no lo lleva.
  DibujoCompartido? operator [](String nombre) =>
      _hechos.putIfAbsent(nombre, () {
        final hacer = _fabricas[nombre];
        return hacer == null ? null : DibujoCompartido._(hacer());
      });

  void cerrar() {
    for (final d in _hechos.values) {
      d?.dibujo.dispose();
    }
    _hechos.clear();
  }
}

/// Un dibujo y la tarjeta que lo tiene ahora. Al cogerlo otra, la de antes se
/// queda con una foto de lo que enseñaba.
class DibujoCompartido {
  DibujoCompartido._(this.dibujo);

  final DibujoPropio dibujo;
  _EscenaPropiaState? _quien;

  void _coger(_EscenaPropiaState quien) {
    if (_quien != quien) _quien?._fotografiar();
    _quien = quien;
  }

  void _soltar(_EscenaPropiaState quien) {
    if (_quien == quien) _quien = null;
  }
}

/// La escena de una tarjeta cuyo dibujo está hecho con código: enseña [paso] y le
/// pasa el dedo. Como `EscenaPorPasos`, pero el dibujo manda en sus juegos.
class EscenaPropia extends StatefulWidget {
  const EscenaPropia({
    super.key,
    required this.compartido,
    required this.tarjeta,
    required this.paso,
    required this.ritmo,
    this.entero = false,
    this.activa = true,
    this.alSeguir,
    this.alCambiarPista,
  });

  /// Las de todos los dibujos.
  static const medidas = Size(360, 256);

  final DibujoCompartido compartido;

  /// Cuál de las del dibujo, desde 0.
  final int tarjeta;
  final int paso;

  /// El de la frase de este paso.
  final RitmoPaso ritmo;

  /// El paso, ya acabado: es lo que se ve al volver atrás.
  final bool entero;

  /// Es la tarjeta que se está viendo. Con `false` no se mueve nada.
  final bool activa;

  /// Un toque que el dibujo no quiere.
  final VoidCallback? alSeguir;

  /// Qué se puede hacer ahora; vacía, nada.
  final ValueChanged<String>? alCambiarPista;

  @override
  State<EscenaPropia> createState() => _EscenaPropiaState();
}

class _EscenaPropiaState extends State<EscenaPropia>
    with SingleTickerProviderStateMixin {
  late final Ticker _reloj = createTicker(_pasar);
  Duration _antes = Duration.zero;

  /// Lo que queda de espera mientras se empieza a leer la frase, y a qué velocidad
  /// se cuenta el paso. Si quien lee toca, ni espera ni freno.
  double _espera = 0;
  double _velocidad = 1;

  /// Cuánto lleva contándose el paso, y si ya se ha pasado solo.
  double _lleva = 0;
  bool _pasado = false;
  bool _reducir = false;
  bool _empezada = false;
  String _pista = '';

  /// Se ha tocado el dibujo en este paso, y cuánto hace.
  bool _jugado = false;
  double _desdeToque = 0;

  /// Lo último que enseñó, si el dibujo lo tiene ya otra tarjeta.
  ui.Picture? _foto;

  DibujoPropio get _dibujo => widget.compartido.dibujo;
  bool get _mia => widget.compartido._quien == this;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reducir = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_empezada && reducir == _reducir) return;
    _empezada = true;
    _reducir = reducir;
    if (widget.activa) _contar();
  }

  @override
  void didUpdateWidget(EscenaPropia anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.compartido != widget.compartido) {
      anterior.compartido._soltar(this);
    }
    if (!widget.activa) {
      _parar();
    } else if (!anterior.activa ||
        anterior.compartido != widget.compartido ||
        anterior.tarjeta != widget.tarjeta ||
        anterior.paso != widget.paso ||
        anterior.entero != widget.entero) {
      _contar();
    }
  }

  @override
  void dispose() {
    widget.compartido._soltar(this);
    _reloj.dispose();
    _foto?.dispose();
    super.dispose();
  }

  void _contar() {
    widget.compartido._coger(this);
    _foto?.dispose();
    _foto = null;
    _dibujo
      ..quieto = _reducir
      ..pon(widget.tarjeta, widget.paso, widget.entero || _reducir);
    _jugado = false;
    _lleva = 0;
    _pasado = widget.entero || _reducir;
    _espera = _pasado ? 0 : widget.ritmo.espera;
    _velocidad = widget.ritmo.velocidad(
      _dibujo.dura(widget.tarjeta, widget.paso),
    );
    if (!_reloj.isActive) {
      _antes = Duration.zero;
      unawaited(_reloj.start());
    }
    // Se puede estar construyendo: quien la escribe no se cambia a medias.
    SchedulerBinding.instance.addPostFrameCallback((_) => _mirarPista());
  }

  void _parar() {
    if (_reloj.isActive) _reloj.stop();
  }

  void _pasar(Duration t) {
    var dt = (t - _antes).inMicroseconds / 1e6;
    _antes = t;
    _desdeToque += dt;
    if (!_mia) return _parar();
    if (_espera > 0) {
      _espera -= dt;
      return _mirarPista();
    }
    final dura = _dibujo.dura(widget.tarjeta, widget.paso);
    if (_lleva < dura) dt *= _velocidad;
    _dibujo.avanza(dt);
    _lleva += dt;
    if (!_pasado && _lleva >= dura) {
      _pasado = true;
      if (_dibujo.pasaSolo(widget.tarjeta, widget.paso)) {
        widget.alSeguir?.call();
      }
    }
    _mirarPista();
  }

  /// Un toque que el dibujo no quiere. Como en `EscenaPorPasos`: sin jugar, fallar
  /// por poco no se lleva la tarjeta, y recién jugado, un segundo toque tampoco.
  void _tocar() {
    if (_pista.isNotEmpty && !_jugado) return;
    if (_jugado && _desdeToque < 0.7) return;
    widget.alSeguir?.call();
  }

  void _mirarPista() {
    if (!mounted || !_mia || !widget.activa) return;
    final pista = _dibujo.pista();
    if (pista == _pista) return;
    _pista = pista;
    widget.alCambiarPista?.call(pista);
  }

  void _fotografiar() {
    final grabadora = ui.PictureRecorder();
    _dibujo.pinta(Canvas(grabadora), EscenaPropia.medidas);
    _foto?.dispose();
    _foto = grabadora.endRecording();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: EscenaPropia.medidas.aspectRatio,
    child: LayoutBuilder(
      builder: (context, hueco) {
        final escala = hueco.maxWidth / EscenaPropia.medidas.width;
        return RawGestureDetector(
          gestures: {
            _Dedo: GestureRecognizerFactoryWithHandlers<_Dedo>(
              _Dedo.new,
              (r) => r
                ..alBajar = ((p) {
                  if (!widget.activa || !_mia) return false;
                  if (!_dibujo.baja(p.dx / escala, p.dy / escala)) return false;
                  _espera = 0;
                  _velocidad = 1;
                  _jugado = true;
                  _desdeToque = 0;
                  return true;
                })
                ..alMover = ((p) => _dibujo.mueve(p.dx / escala, p.dy / escala))
                ..alSubir = ((p) => _dibujo.sube(p.dx / escala, p.dy / escala)),
            ),
          },
          excludeFromSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: _tocar,
            child: Semantics(
              image: true,
              label: AppLocalizations.of(context)!.pildoraVisual,
              child: RepaintBoundary(
                child: CustomPaint(
                  key: const ValueKey('escena_propia'),
                  painter: _Pintor(this),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _Pintor extends CustomPainter {
  _Pintor(this.escena) : super(repaint: escena._dibujo);

  final _EscenaPropiaState escena;

  @override
  void paint(Canvas canvas, Size size) {
    if (escena._mia) return escena._dibujo.pinta(canvas, size);
    // Sin empezar no hay nada que enseñar: solo la noche.
    final foto = escena._foto;
    if (foto == null) return;
    canvas
      ..save()
      ..scale(size.width / EscenaPropia.medidas.width)
      ..drawPicture(foto)
      ..restore();
  }

  @override
  bool shouldRepaint(_Pintor anterior) => true;
}

/// El dedo, si el dibujo se lo queda: desde que baja, sin esperar a que se mueva.
/// Si esperara, arrastrar de lado pasaría de tarjeta.
class _Dedo extends OneSequenceGestureRecognizer {
  bool Function(Offset p) alBajar = (_) => false;
  void Function(Offset p) alMover = (_) {};
  void Function(Offset p) alSubir = (_) {};

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      super.isPointerAllowed(event) && alBajar(event.localPosition);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) alMover(event.localPosition);
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      alSubir(event.localPosition);
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'dedo del dibujo propio';
}
