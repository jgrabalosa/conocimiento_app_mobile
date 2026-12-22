import 'package:flutter/material.dart';

/// Un brinco corto de lo que lleva dentro: crece un poco y vuelve. Salta
/// cuando [senal] cambia o, con [alAparecer], al montarse. Si en ese momento
/// está tapado por otra pantalla o en una pestaña que no se ve, espera a verse.
/// Con «reducir movimiento» no se mueve, pero [alSaltar] llega igual.
class Brinco extends StatefulWidget {
  const Brinco({
    super.key,
    this.senal = 0,
    this.alAparecer = false,
    this.alSaltar,
    this.crece = 1.25,
    required this.child,
  });

  final int senal;
  final bool alAparecer;

  /// Justo al saltar, ya a la vista (para una vibración).
  final VoidCallback? alSaltar;

  /// Hasta cuánto crece.
  final double crece;
  final Widget child;

  static const Duration duracion = Duration(milliseconds: 420);

  @override
  State<Brinco> createState() => _BrincoState();
}

class _BrincoState extends State<Brinco> with SingleTickerProviderStateMixin {
  late final AnimationController _reloj = AnimationController(
    vsync: this,
    duration: Brinco.duracion,
  );
  late final Animation<double> _escala = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: widget.crece,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: widget.crece,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeInOutCubic)),
      weight: 60,
    ),
  ]).animate(_reloj);

  /// Hay un salto esperando a que se vea.
  late bool _pendiente = widget.alAparecer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // `TickerMode` está apagado en lo que tapa otra pantalla.
    if (TickerMode.valuesOf(context).enabled) _saltar();
  }

  @override
  void didUpdateWidget(Brinco anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.senal == widget.senal) return;
    _pendiente = true;
    if (TickerMode.valuesOf(context).enabled) _saltar();
  }

  void _saltar() {
    if (!_pendiente) return;
    _pendiente = false;
    widget.alSaltar?.call();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _reloj.forward(from: 0);
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _escala, child: widget.child);
}
