import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/biblioteca.dart';
import '../theme/color_rama.dart';
import 'dibujo_portada.dart';

/// Una píldora suya en la Biblioteca: su portada en pequeño y el título. La
/// leída lleva una marca; la que está por leer, sus minutos.
class CeldaPildora extends StatelessWidget {
  const CeldaPildora({
    super.key,
    required this.celda,
    required this.tema,
    required this.alTocar,
  });

  final Celda celda;
  final TemaColeccion tema;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    final id = identidad(context);
    final color = colorDeRama(context, tema.color);
    final forma = formaIdentidad(id, radio: id.radioSecundario);
    final leida = celda.estado == EstadoCelda.leida;
    final minutos = celda.minutos;
    final grande = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Semantics(
      container: true,
      button: true,
      label: [
        celda.titulo,
        if (leida)
          l.bibliotecaLeida
        else if (minutos != null)
          l.pildoraMinutos(minutos),
        if (celda.guardada) l.bibliotecaGuardada,
      ].join(', '),
      onTap: alTocar,
      excludeSemantics: true,
      child: InkWell(
        onTap: alTocar,
        customBorder: forma,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: ShapeDecoration(color: color, shape: forma),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Stack(
                  children: [
                    Center(
                      child: DibujoPortada(
                        svg: celda.portadaSvg,
                        rama: color,
                        codigoRama: tema.codigo,
                        alto: 64,
                      ),
                    ),
                    if (leida)
                      Positioned(
                        top: 0,
                        right: AppSpacing.sm,
                        child: _marca(LucideIcons.circleCheckBig, color),
                      ),
                    if (celda.guardada)
                      Positioned(
                        top: 0,
                        left: AppSpacing.sm,
                        child: _marca(LucideIcons.bookmark, color),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              celda.titulo,
              // Con la letra grande, entero: con «ellipsis» y sin tope de líneas
              // se queda en una.
              maxLines: grande ? null : 3,
              overflow: grande ? null : TextOverflow.ellipsis,
              style: letra.labelMedium?.copyWith(color: t.text),
            ),
            if (!leida && minutos != null)
              Text(
                l.pildoraMinutos(minutos),
                style: letra.labelSmall?.copyWith(color: t.textMuted),
              ),
          ],
        ),
      ),
    );
  }

  Widget _marca(IconData icono, Color color) =>
      Icon(icono, size: 16, color: sobreRama(color));
}

/// Una que aún no tiene: ni el título se sabe.
class CeldaTapada extends StatelessWidget {
  const CeldaTapada({super.key, required this.alTocar});

  final VoidCallback alTocar;

  /// Lo mínimo para acertar con el dedo.
  static const double lado = 48;

  @override
  Widget build(BuildContext context) {
    final t = tokens(context);
    final id = identidad(context);
    final forma = formaIdentidad(id, radio: id.radioSecundario);
    return Semantics(
      container: true,
      button: true,
      label: AppLocalizations.of(context)!.bibliotecaTapada,
      onTap: alTocar,
      excludeSemantics: true,
      child: Material(
        color: t.inactivo,
        shape: forma,
        child: InkWell(
          onTap: alTocar,
          customBorder: forma,
          child: SizedBox.square(
            dimension: lado,
            child: Center(
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: Text(
                  '?',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: t.text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
