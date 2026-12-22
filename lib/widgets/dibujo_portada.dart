import 'package:flutter/material.dart';

import '../theme/color_rama.dart';
import 'visual_pildora.dart';

/// El dibujo de la portada sobre su disco. Va encima del color de la rama.
class DibujoPortada extends StatelessWidget {
  const DibujoPortada({
    super.key,
    required this.svg,
    required this.rama,
    this.alto = 240,
  });

  final String svg;
  final Color rama;
  final double alto;

  @override
  Widget build(BuildContext context) => SizedBox(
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
        VisualPildora(
          svg: svg,
          colores: ColoresDibujo.portada(rama),
          altoMaximo: alto * 0.84,
        ),
      ],
    ),
  );
}
