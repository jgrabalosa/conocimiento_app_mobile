import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'texto_pildora.dart';

/// Nori y su bocadillo. No hace scroll. Con [enFila], Nori a la izquierda y el
/// bocadillo a su lado; si no, uno encima del otro.
class NoriDice extends StatelessWidget {
  const NoriDice({
    super.key,
    required this.texto,
    this.estado = 'feliz',
    this.tamano = 96,
    this.enFila = false,
    this.debajo,
  });

  final String texto;
  final String estado;
  final double tamano;
  final bool enFila;

  /// Lo que va después del bocadillo.
  final Widget? debajo;

  @override
  Widget build(BuildContext context) {
    // La fase puede llegar después de pintar, o cambiar con lo que se gana.
    final nori = ExcludeSemantics(
      child: ValueListenableBuilder<String?>(
        valueListenable: faseMascotaNotifier,
        builder: (context, fase, _) => MascotaAnimadaViva(
          fase: fase ?? 'CRIA',
          estado: estado,
          tamano: tamano,
          vestida: true,
        ),
      ),
    );
    final bocadillo = SuperficieIdentidad(
      elegible: true,
      child: TextoPildora(texto),
    );
    final despues = debajo;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (enFila)
          Row(
            children: [
              nori,
              const SizedBox(width: AppSpacing.ms),
              Expanded(child: bocadillo),
            ],
          )
        else ...[
          Center(child: nori),
          const SizedBox(height: AppSpacing.md),
          bocadillo,
        ],
        if (despues != null) ...[
          const SizedBox(height: AppSpacing.md),
          despues,
        ],
      ],
    );
  }
}
