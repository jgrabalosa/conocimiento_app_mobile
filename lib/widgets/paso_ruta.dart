import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

/// Un paso del camino de una ruta: el punto y el trozo de línea que lo une
/// con el de antes y el de después, a la izquierda de su contenido.
class PasoRuta extends StatelessWidget {
  const PasoRuta({
    super.key,
    required this.color,
    this.hecho = false,
    this.primero = false,
    this.ultimo = false,
    required this.child,
  });

  /// El de la rama; en un nivel cerrado, `inactivo`.
  final Color color;

  /// El punto va relleno.
  final bool hecho;
  final bool primero;
  final bool ultimo;
  final Widget child;

  static const double _carril = 32;
  static const double _punto = 16;

  /// A qué altura queda el punto: la del título de la fila.
  static const double _altura = 20;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: _punto / 2 - 1,
        top: primero ? _altura + _punto / 2 : 0,
        bottom: ultimo ? null : 0,
        height: ultimo ? (primero ? 0 : _altura + _punto / 2) : null,
        width: 2,
        child: ColoredBox(color: color),
      ),
      Positioned(
        left: 0,
        top: _altura,
        child: Container(
          key: const ValueKey('paso_punto'),
          width: _punto,
          height: _punto,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hecho ? color : tokens(context).bg,
            border: Border.all(color: color, width: 2),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(left: _carril),
        child: child,
      ),
    ],
  );
}
