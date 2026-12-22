import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../theme/letra_lectura.dart';
import '../theme/papel.dart';
import 'caja_papel.dart';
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
    this.alTocarNori,
    this.etiquetaNori,
    this.enLaPildora = false,
  });

  /// Es texto de la píldora (la frase de la portada, el cierre): va en
  /// `LetraLectura.mediana`. Si no (Hoy, bandeja, freno), en la letra de la
  /// identidad, como siempre.
  final bool enLaPildora;

  final String texto;
  final String estado;
  final double tamano;
  final bool enFila;

  /// Lo que va después del bocadillo.
  final Widget? debajo;

  /// Tocar a Nori (en Hoy, abre su cuarto). Sin él, Nori no se toca.
  final VoidCallback? alTocarNori;

  /// Lo que dice el lector de pantalla de Nori; solo con [alTocarNori].
  final String? etiquetaNori;

  @override
  Widget build(BuildContext context) {
    final tocar = alTocarNori;
    // La fase puede llegar después de pintar, o cambiar con lo que se gana.
    Widget nori = ExcludeSemantics(
      child: ValueListenableBuilder<String?>(
        valueListenable: faseMascotaNotifier,
        builder: (context, fase, _) => MascotaAnimadaViva(
          fase: fase ?? 'CRIA',
          estado: estado,
          tamano: tamano,
          vestida: true,
          permiteToque: tocar != null,
          onToque: tocar,
        ),
      ),
    );
    if (tocar != null) {
      nori = Semantics(
        key: const ValueKey('nori_tocable'),
        container: true,
        button: true,
        label: etiquetaNori,
        onTap: tocar,
        child: nori,
      );
    }
    final bocadillo = CajaPapel(
      elegible: true,
      child: TextoPildora(
        texto,
        estilo: enLaPildora
            ? LetraLectura.en(context, tintas(context).text).mediana
            : Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.55),
      ),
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
