import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

/// El Nori con el libro del icono, para la bienvenida: la imagen del icono en
/// un cuadrado de esquinas redondas, como en el lanzador y como en Norday
/// Focus. Es decorativa: no la lee el lector de pantalla.
class NoriBienvenidaConocimiento extends StatelessWidget {
  const NoriBienvenidaConocimiento({super.key});

  static const String ruta = 'store/icono_conocimiento_legado_512.png';

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.xl),
    child: Image.asset(
      ruta,
      width: 140,
      height: 140,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    ),
  );
}
