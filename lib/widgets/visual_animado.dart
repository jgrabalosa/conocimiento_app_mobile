import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/guion_dibujo.dart';
import '../theme/color_rama.dart';
import '../theme/papel.dart';

/// La animación de [json], o `null` si está rota: un JSON malo no puede tumbar
/// la píldora.
LottieComposition? leerAnimacion(String json) {
  // Solo dice qué dibujo es, y no está en esta versión: sale el quieto.
  if (DibujoPedido.leer(json) != null) return null;
  try {
    final c = LottieComposition.parseJsonBytes(utf8.encode(json));
    if (c.bounds.width <= 0 || c.bounds.height <= 0) return null;
    if (c.duration <= Duration.zero || c.layers.isEmpty) return null;
    return c;
  } catch (e) {
    debugPrint('Animación rota, sale el dibujo: $e');
    return null;
  }
}

/// Los rellenos y trazos dicen su color con el nombre (`nm`): `texto`, `acento`
/// o `exito`. Lo que no lleve ninguno se queda como venga.
LottieDelegates tintarAnimacion(ColoresDibujo colores) => LottieDelegates(
  values: [
    for (final (nombre, color) in [
      ('texto', colores.texto),
      ('acento', colores.acento),
      ('exito', colores.exito),
    ]) ...[
      ValueDelegate.color(['**', nombre], value: color),
      ValueDelegate.strokeColor(['**', nombre], value: color),
    ],
  ],
);

/// La animación de una tarjeta (un Lottie que llega como texto), con su botón
/// de pausar. Lleva siempre [quieto], el dibujo SVG de esa misma tarjeta: es
/// lo que se ve con «reducir movimiento» y si la animación está rota.
class VisualAnimado extends StatefulWidget {
  const VisualAnimado({
    super.key,
    required this.json,
    required this.quieto,
    required this.activo,
    required this.colores,
    this.envolver,
    this.colorBoton,
    this.altoMaximo = 420,
  });

  final String json;
  final Widget quieto;

  /// Es la tarjeta que se está viendo. Con `false` se para donde esté.
  final bool activo;

  /// Ver [tintarAnimacion].
  final ColoresDibujo colores;

  /// Lo que va alrededor del dibujo y no del botón (el disco de la portada).
  final Widget Function(Widget dibujo)? envolver;

  /// El de «Pausar»; por defecto, `textMuted`.
  final Color? colorBoton;
  final double altoMaximo;

  @override
  State<VisualAnimado> createState() => _VisualAnimadoState();
}

class _VisualAnimadoState extends State<VisualAnimado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reloj = AnimationController(vsync: this);
  LottieComposition? _composicion;
  bool _reducir = false;

  /// Lo que ha pedido la persona con el botón; `null` si no lo ha tocado.
  bool? _mover;

  bool get _enMarcha => _mover ?? !_reducir;

  @override
  void initState() {
    super.initState();
    _leer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducir = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _ajustar();
  }

  @override
  void didUpdateWidget(VisualAnimado anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.json != widget.json) _leer();
    _ajustar();
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  /// Rota, se queda en `null` y sale el dibujo quieto.
  void _leer() {
    _reloj.stop();
    final c = _composicion = leerAnimacion(widget.json);
    if (c == null) return;
    _reloj
      ..duration = c.duration
      ..value = 0;
  }

  void _ajustar() {
    if (_composicion != null && widget.activo && _enMarcha) {
      if (!_reloj.isAnimating) _reloj.repeat();
    } else {
      _reloj.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final composicion = _composicion;
    final envolver = widget.envolver ?? (Widget dibujo) => dibujo;
    if (composicion == null) return envolver(widget.quieto);
    final l = AppLocalizations.of(context)!;
    final color = widget.colorBoton ?? tintas(context).textMuted;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Quien pide menos movimiento ve el dibujo hasta que pulse «Mover».
        envolver(
          _reducir && _mover == null
              ? widget.quieto
              : _animacion(composicion, l),
        ),
        TextButton.icon(
          key: const ValueKey('visual_pausar'),
          style: TextButton.styleFrom(foregroundColor: color),
          onPressed: () {
            setState(() => _mover = !_enMarcha);
            _ajustar();
          },
          icon: Icon(
            _enMarcha ? LucideIcons.pause : LucideIcons.play,
            size: 16,
          ),
          label: Text(_enMarcha ? l.visualPausar : l.visualMover),
        ),
      ],
    );
  }

  Widget _animacion(LottieComposition composicion, AppLocalizations l) =>
      Semantics(
        image: true,
        label: l.pildoraVisual,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: widget.altoMaximo),
          child: AspectRatio(
            aspectRatio: composicion.bounds.width / composicion.bounds.height,
            child: Lottie(
              key: const ValueKey('visual_lottie'),
              composition: composicion,
              controller: _reloj,
              delegates: tintarAnimacion(widget.colores),
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
}
