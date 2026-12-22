import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';
import 'cartel_pildora.dart';

/// Desplazamiento horizontal a partir del cual soltar cuenta como decisión.
/// Por debajo, la tarjeta vuelve al centro.
const double _umbral = 100;

/// Inclinación máxima al arrastrar, en radianes (~2,3°). Es un guiño de que la
/// tarjeta se mueve, no un volteo.
const double _inclinacionMaxima = 0.04;

const Duration _duracionVuelta = Duration(milliseconds: 250);
const Duration _duracionSalida = Duration(milliseconds: 300);

/// La tarjeta del bucle, con swipe. Presentación pura: recibe una píldora y
/// dos callbacks, y no sabe nada de red ni de qué viene después.
///
/// Gesto y botones no son dos caminos distintos: los dos acaban en el mismo
/// `_lanzarFuera`, que anima la tarjeta hacia el lado que toque y sólo
/// entonces dispara el callback. Así la animación es idéntica se llegue por
/// donde se llegue, y un doble disparo es imposible.
///
/// Los botones no son un "por si acaso" del gesto: son la vía garantizada de
/// que el bucle avance aunque el arrastre tenga algún caso raro sin cubrir, y
/// la única forma razonable de probar esto en un test de widget.
class TarjetaPildora extends StatefulWidget {
  final PildoraResumen pildora;
  final VoidCallback onMatch;
  final VoidCallback onDescartar;

  /// El dibujo de la portada, si la píldora lo trae.
  final String? portadaSvg;

  const TarjetaPildora({
    super.key,
    required this.pildora,
    this.portadaSvg,
    required this.onMatch,
    required this.onDescartar,
  });

  @override
  State<TarjetaPildora> createState() => _TarjetaPildoraState();
}

class _TarjetaPildoraState extends State<TarjetaPildora>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controlador;

  /// Cuánto se ha movido la tarjeta desde el centro. Es la única fuente de
  /// verdad de la posición: la escriben tanto el dedo como la animación.
  double _desplazamiento = 0;
  double _desde = 0;
  double _hasta = 0;

  /// Una tarjeta decide una sola vez. Mientras se va, ni el gesto ni los
  /// botones vuelven a disparar nada.
  bool _decidido = false;

  @override
  void initState() {
    super.initState();
    _controlador = AnimationController(vsync: this, duration: _duracionVuelta)
      ..addListener(() {
        final avance = Curves.easeOut.transform(_controlador.value);
        setState(() => _desplazamiento = _desde + (_hasta - _desde) * avance);
      });
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _animarHasta(
    double destino,
    Duration duracion, {
    VoidCallback? alTerminar,
  }) {
    _desde = _desplazamiento;
    _hasta = destino;
    _controlador
      ..duration = duracion
      ..reset();
    _controlador.forward().whenComplete(() {
      if (mounted) alTerminar?.call();
    });
  }

  void _alArrastrar(DragUpdateDetails detalles) {
    if (_decidido) return;
    // Si venía volviendo al centro y el dedo la agarra otra vez, manda el dedo.
    _controlador.stop();
    setState(() => _desplazamiento += detalles.delta.dx);
  }

  void _alSoltar(DragEndDetails detalles) {
    if (_decidido) return;
    if (_desplazamiento.abs() >= _umbral) {
      _lanzarFuera(haciaDerecha: _desplazamiento > 0);
    } else {
      _animarHasta(0, _duracionVuelta);
    }
  }

  /// El único punto de confirmación: derecha es match, izquierda es descarte.
  void _lanzarFuera({required bool haciaDerecha}) {
    if (_decidido) return;
    setState(() => _decidido = true);
    unawaited(HapticFeedback.lightImpact());
    final ancho = MediaQuery.sizeOf(context).width;
    // Con «reducir movimiento» la tarjeta se va de golpe, pero el aviso llega.
    final quieta = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _animarHasta(
      haciaDerecha ? ancho * 1.5 : -ancho * 1.5,
      quieta ? Duration.zero : _duracionSalida,
      alTerminar: haciaDerecha ? widget.onMatch : widget.onDescartar,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = tokens(context);
    // -1 = descarte del todo, 0 = centrada, 1 = match del todo. Vale para la
    // inclinación y para la opacidad del sello a la vez.
    final intencion = (_desplazamiento / _umbral).clamp(-1.0, 1.0);

    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onPanUpdate: _alArrastrar,
            onPanEnd: _alSoltar,
            child: Transform.translate(
              offset: Offset(_desplazamiento, 0),
              child: Transform.rotate(
                angle: intencion * _inclinacionMaxima,
                child: _tarjeta(t, intencion),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _botones(t),
      ],
    );
  }

  Widget _tarjeta(TokensContextuales t, double intencion) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CartelPildora(
          pildora: widget.pildora,
          portadaSvg: widget.portadaSvg,
          llenar: true,
        ),
        _sello(t, intencion),
      ],
    );
  }

  /// Insinúa hacia dónde va la cosa mientras se arrastra. Aparece del lado al
  /// que se empuja y se desvanece solo al volver al centro.
  Widget _sello(TokensContextuales t, double intencion) {
    final esMatch = intencion > 0;
    final color = esMatch ? t.success : Theme.of(context).colorScheme.error;

    return Positioned(
      top: AppSpacing.lg,
      left: esMatch ? AppSpacing.lg : null,
      right: esMatch ? null : AppSpacing.lg,
      child: Opacity(
        opacity: intencion.abs(),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.92),
            border: Border.all(color: Colors.white70),
          ),
          child: Icon(
            esMatch ? LucideIcons.check : LucideIcons.x,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }

  Widget _botones(TokensContextuales t) {
    final rojo = Theme.of(context).colorScheme.error;

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _decidido
                ? null
                : () => _lanzarFuera(haciaDerecha: false),
            icon: const Icon(LucideIcons.x, size: 18),
            label: Text(AppLocalizations.of(context)!.tarjetaDescartar),
            style: OutlinedButton.styleFrom(
              foregroundColor: rojo,
              side: BorderSide(color: rojo.withValues(alpha: 0.5)),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.ms),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _decidido
                ? null
                : () => _lanzarFuera(haciaDerecha: true),
            icon: const Icon(LucideIcons.bookmarkPlus, size: 18),
            label: Text(AppLocalizations.of(context)!.tarjetaParaLeer),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.ms),
            ),
          ),
        ),
      ],
    );
  }
}
