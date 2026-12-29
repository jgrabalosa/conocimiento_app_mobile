import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../models/match.dart';
import '../models/temas.dart';
import '../theme/color_rama.dart';
import 'dibujo_portada.dart';

/// Lo que mide un gancho como poco: su dibujo y algo de aire.
const double _alto = 104;
const double _anchoDibujo = 96;

/// Una píldora de la entrada: su dibujo sobre el color de su tema y, al lado, el
/// tema y el gancho entero, ocupe lo que ocupe.
class GanchoEntrada extends StatelessWidget {
  const GanchoEntrada({
    super.key,
    required this.tema,
    required this.tarjeta,
    required this.alTocar,
  });

  final Tema tema;
  final TarjetaMatch tarjeta;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final letra = Theme.of(context).textTheme;
    final color = colorDeRama(context, tema.color);
    final gancho = tarjeta.pildora.gancho;
    return Semantics(
      container: true,
      button: true,
      label: '${tema.nombre}. $gancho',
      onTap: alTocar,
      excludeSemantics: true,
      child: _Marco(
        alTocar: alTocar,
        color: color,
        dibujo: DibujoPortada(
          svg: tarjeta.portadaSvg,
          rama: color,
          codigoRama: tema.codigo,
          alto: 80,
        ),
        texto: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tema.nombre, style: letra.labelMedium?.copyWith(color: color)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              gancho,
              style: letra.bodyLarge?.copyWith(
                color: tokens(context).text,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Los ganchos mientras llegan, con su mismo sitio.
class HuecosEntrada extends StatelessWidget {
  const HuecosEntrada({super.key, required this.cuantos});

  final int cuantos;

  @override
  Widget build(BuildContext context) => SkeletonPulso(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < cuantos; i++)
          _Marco(
            color: tokens(context).inactivo,
            texto: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 72, height: 12),
                SizedBox(height: AppSpacing.sm),
                SkeletonBox(height: 16),
                SizedBox(height: AppSpacing.sm),
                SkeletonBox(width: 140, height: 16),
              ],
            ),
          ),
      ],
    ),
  );
}

/// La tarjeta: a la izquierda, un paño de [color] de arriba abajo con [dibujo].
class _Marco extends StatelessWidget {
  const _Marco({
    required this.color,
    required this.texto,
    this.dibujo,
    this.alTocar,
  });

  final Color color;
  final Widget texto;
  final Widget? dibujo;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final id = identidad(context);
    // Con la letra muy grande el sitio es del texto: del dibujo queda su color.
    final conDibujo = MediaQuery.textScalerOf(context).scale(1) <= 1.5;
    return SuperficieIdentidad(
      elegible: true,
      margen: const EdgeInsets.only(bottom: AppSpacing.ms),
      // El paño no pisa el filo de la tarjeta.
      relleno: const EdgeInsets.all(2),
      onTap: alTocar,
      child: ClipPath(
        clipper: ShapeBorderClipper(
          shape: formaIdentidad(id, radio: id.radioSecundario - 2),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _alto),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(
                  color: color,
                  child: SizedBox(
                    width: conDibujo ? _anchoDibujo : AppSpacing.sm,
                    child: conDibujo ? Center(child: dibujo) : null,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.ms,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: texto,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
