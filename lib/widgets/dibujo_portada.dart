import 'package:flutter/material.dart';

import '../theme/color_rama.dart';
import '../theme/icono_rama.dart';
import 'visual_animado.dart';
import 'visual_pildora.dart';

/// El dibujo de la portada sobre su disco. Va encima del color de la rama.
/// Con [animado], se mueve y lleva debajo el botón de pausar.
class DibujoPortada extends StatelessWidget {
  const DibujoPortada({
    super.key,
    required this.svg,
    required this.rama,
    this.codigoRama,
    this.alto = 240,
    this.animado,
    this.activo = true,
  });

  /// Sin él, el disco lleva el icono de la rama.
  final String? svg;
  final Color rama;

  /// El código de la rama (`mente`…), para el icono de reserva.
  final String? codigoRama;
  final double alto;
  final String? animado;
  final bool activo;

  @override
  Widget build(BuildContext context) {
    final colores = ColoresDibujo.portada(rama);
    final dibujo = svg;
    if (dibujo == null) {
      return _disco(
        ExcludeSemantics(
          child: Icon(
            iconoDeRama(codigoRama),
            size: alto * 0.55,
            color: sobreRama(rama),
          ),
        ),
      );
    }
    final quieto = VisualPildora(
      svg: dibujo,
      colores: colores,
      altoMaximo: alto * 0.84,
    );
    final json = animado;
    if (json == null) return _disco(quieto);
    return VisualAnimado(
      json: json,
      quieto: quieto,
      activo: activo,
      colores: colores,
      colorBoton: colores.texto,
      altoMaximo: alto * 0.84,
      envolver: _disco,
    );
  }

  Widget _disco(Widget dibujo) => SizedBox(
    height: alto,
    child: Stack(
      alignment: Alignment.center,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: discoDeRama(rama),
          ),
          child: SizedBox.square(dimension: alto),
        ),
        dibujo,
      ],
    ),
  );
}
