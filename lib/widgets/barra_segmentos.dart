import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../theme/papel.dart';

/// Por dónde va la lectura: un segmento por página, los ya vistos en [color].
class BarraSegmentos extends StatelessWidget {
  const BarraSegmentos({
    super.key,
    required this.total,
    required this.hechos,
    required this.color,
    this.ultimo = 1,
    this.etiquetaSemantica,
  });

  final int total;
  final int hechos;

  /// Cuánto lleva el último de los hechos, de 0 a 1.
  final double ultimo;
  final Color color;
  final String? etiquetaSemantica;

  @override
  Widget build(BuildContext context) {
    final apagado = tintas(context).inactivo;
    return Semantics(
      label: etiquetaSemantica,
      // Al pasar de tarjeta, TalkBack dice por cuál va.
      liveRegion: etiquetaSemantica != null,
      child: Row(
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.capsula),
                  child: ColoredBox(
                    color: apagado,
                    child: SizedBox(
                      height: AppSpacing.xs,
                      child: i < hechos
                          ? FractionallySizedBox(
                              alignment: AlignmentDirectional.centerStart,
                              widthFactor: i == hechos - 1 ? ultimo : 1,
                              child: ColoredBox(color: color),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
