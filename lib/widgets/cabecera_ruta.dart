import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/ruta.dart';
import '../theme/color_rama.dart';
import 'barra_avance.dart';
import 'dibujo_portada.dart';

/// La cabecera de una ruta: a todo lo ancho y desde el borde de arriba, en el
/// color de su rama y redonda por abajo. «Atrás», la rama, el título, la
/// descripción, el dibujo y por dónde va.
class CabeceraRuta extends StatelessWidget {
  const CabeceraRuta({
    super.key,
    required this.ruta,
    required this.colorRama,
    this.codigoRama,
    this.nombreRama,
    required this.alVolver,
  });

  final RutaResumen ruta;

  /// `#RRGGBB`, como viene del servidor.
  final String? colorRama;
  final String? codigoRama;
  final String? nombreRama;
  final VoidCallback alVolver;

  static const double _dibujo = 104;

  /// Por debajo, o con la letra muy grande, el texto se queda con todo el ancho.
  static const double anchoConDibujo = 260;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final id = identidad(context);
    final rama = colorDeRama(context, colorRama);
    final tinta = sobreRama(rama);
    final texto = Theme.of(context).textTheme;
    final grande = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final descripcion = ruta.descripcion ?? '';
    final nombre = nombreRama ?? '';
    final completa = ruta.total > 0 && ruta.hechas >= ruta.total;
    return Material(
      color: rama,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(id.radioHero),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          MediaQuery.paddingOf(context).top + AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    key: const ValueKey('ruta_atras'),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    icon: Icon(LucideIcons.arrowLeft, color: tinta),
                    onPressed: alVolver,
                  ),
                ),
                LayoutBuilder(
                  builder: (context, caja) => Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (nombre.isNotEmpty) ...[
                              Text(
                                nombre,
                                style: texto.labelLarge?.copyWith(color: tinta),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                            ],
                            Semantics(
                              header: true,
                              child: Text(
                                ruta.titulo,
                                style: texto.headlineLarge?.copyWith(
                                  color: tinta,
                                ),
                              ),
                            ),
                            if (descripcion.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                descripcion,
                                style: texto.titleMedium?.copyWith(
                                  color: tinta,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!grande && caja.maxWidth >= anchoConDibujo) ...[
                        const SizedBox(width: AppSpacing.md),
                        SizedBox(
                          width: _dibujo,
                          child: ExcludeSemantics(
                            child: DibujoPortada(
                              svg: ruta.portadaSvg,
                              rama: rama,
                              codigoRama: codigoRama,
                              alto: _dibujo,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (ruta.hechas == 0)
                  Text(
                    l.rutaSinEmpezar(ruta.total),
                    style: texto.labelLarge?.copyWith(color: tinta),
                  )
                else ...[
                  BarraAvance(
                    hechas: ruta.hechas,
                    total: ruta.total,
                    tinta: tinta,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      if (completa) ...[
                        Icon(
                          LucideIcons.circleCheckBig,
                          size: 16,
                          color: tinta,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      Expanded(
                        child: Text(
                          completa
                              ? l.rutaCompleta
                              : l.hoyRutaProgreso(ruta.hechas, ruta.total),
                          style: texto.labelLarge?.copyWith(color: tinta),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
