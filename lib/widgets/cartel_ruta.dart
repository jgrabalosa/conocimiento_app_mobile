import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/ruta.dart';
import '../theme/color_rama.dart';
import 'dibujo_portada.dart';

/// Una ruta sobre el color de su rama: qué es, por dónde va y el dibujo de su
/// primera píldora. En Explorar se toca; en la ruta es la cabecera.
class CartelRuta extends StatelessWidget {
  const CartelRuta({
    super.key,
    required this.ruta,
    required this.colorRama,
    this.codigoRama,
    this.nombreRama,
    this.alTocar,
    this.conTitulo = true,
  });

  final RutaResumen ruta;

  /// El código de su rama, para el icono si la ruta no trae dibujo.
  final String? codigoRama;

  /// El nombre de su rama, arriba del todo.
  final String? nombreRama;

  /// `#RRGGBB`, como viene del servidor.
  final String? colorRama;
  final VoidCallback? alTocar;

  /// Con `false`, en grande va la descripción (el título ya está en la barra).
  final bool conTitulo;

  static const double _dibujo = 96;

  /// Por debajo, o con la letra muy grande, el texto se queda con todo el ancho.
  static const double anchoConDibujo = 260;

  @override
  Widget build(BuildContext context) {
    final id = identidad(context);
    final rama = colorDeRama(context, colorRama);
    final forma = formaIdentidad(id, radio: id.radioHero);
    final svg = ruta.portadaSvg;
    final grande = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    return Material(
      color: rama,
      shape: forma,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: LayoutBuilder(
            builder: (context, caja) => Row(
              children: [
                Expanded(child: _texto(context, rama)),
                if (!grande && caja.maxWidth >= anchoConDibujo) ...[
                  const SizedBox(width: AppSpacing.md),
                  SizedBox(
                    width: _dibujo,
                    child: ExcludeSemantics(
                      child: DibujoPortada(
                        svg: svg,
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
        ),
      ),
    );
  }

  Widget _texto(BuildContext context, Color rama) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final tinta = sobreRama(rama);
    final descripcion = ruta.descripcion ?? '';
    final completa = ruta.total > 0 && ruta.hechas >= ruta.total;
    final sinEmpezar = ruta.hechas == 0;
    final nombre = nombreRama;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (nombre != null && nombre.isNotEmpty) ...[
          Text(nombre, style: texto.labelLarge?.copyWith(color: tinta)),
          const SizedBox(height: AppSpacing.xs),
        ],
        if (conTitulo)
          Text(ruta.titulo, style: texto.headlineSmall?.copyWith(color: tinta)),
        if (conTitulo && descripcion.isNotEmpty)
          const SizedBox(height: AppSpacing.xs),
        if (descripcion.isNotEmpty)
          Text(
            descripcion,
            maxLines: conTitulo ? 2 : null,
            overflow: conTitulo ? TextOverflow.ellipsis : null,
            style: (conTitulo ? texto.bodyMedium : texto.titleMedium)?.copyWith(
              color: tinta,
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        if (sinEmpezar)
          Text(
            l.rutaSinEmpezar(ruta.total),
            style: texto.labelLarge?.copyWith(color: tinta),
          )
        else ...[
          _barra(tinta),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              if (completa) ...[
                Icon(LucideIcons.circleCheckBig, size: 16, color: tinta),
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
    );
  }

  /// La `BarraProgreso` del core es verde: aquí va encima de cualquier color.
  Widget _barra(Color tinta) {
    final valor = ruta.total == 0
        ? 0.0
        : (ruta.hechas / ruta.total).clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.capsula),
        child: ColoredBox(
          color: tinta.withValues(alpha: 0.22),
          child: SizedBox(
            height: AppSpacing.sm,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: valor,
              child: ColoredBox(color: tinta),
            ),
          ),
        ),
      ),
    );
  }
}
