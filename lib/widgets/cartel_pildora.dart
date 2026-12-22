import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';
import '../theme/color_rama.dart';
import 'dibujo_portada.dart';

/// La portada de una píldora en pequeño, sobre el color de su rama: el dibujo
/// si lo hay, la rama y los minutos, y el gancho en grande. La usan Hoy y
/// Match.
class CartelPildora extends StatelessWidget {
  const CartelPildora({
    super.key,
    required this.pildora,
    this.portadaSvg,
    this.conGancho = true,
    this.llenar = false,
    this.pie,
  });

  /// Lo que va al pie del cartel (en Hoy, el avance de la ruta). Lo pinta quien
  /// lo pasa, con [sobreRama] si quiere la tinta del cartel. Solo sin [llenar].
  final Widget? pie;

  final PildoraResumen pildora;
  final String? portadaSvg;

  /// Con `false` (ya se leyó: solo falta su reto), en grande va el título.
  final bool conGancho;

  /// Ocupa todo el alto que le den, con el texto abajo (la tarjeta de Match).
  /// Lo que no quepa se recorta. Con `false`, mide lo que necesite.
  final bool llenar;

  /// Por debajo de este alto, en Match, el dibujo no cabe con el texto.
  static const double altoConDibujo = 340;

  @override
  Widget build(BuildContext context) {
    final id = identidad(context);
    final rama = colorDeRama(context, pildora.rama?.color);
    final forma = formaIdentidad(id, radio: id.radioHero);
    return DecoratedBox(
      decoration: ShapeDecoration(color: rama, shape: forma),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: forma),
        child: llenar
            ? LayoutBuilder(
                builder: (context, caja) => _lleno(context, caja, rama),
              )
            : Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DibujoPortada(
                      svg: portadaSvg,
                      rama: rama,
                      codigoRama: pildora.rama?.codigo,
                      alto: 180,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _texto(context, rama),
                    if (pie != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      pie!,
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _lleno(BuildContext context, BoxConstraints caja, Color rama) {
    final conDibujo = caja.maxHeight >= altoConDibujo;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (conDibujo)
          Positioned(
            top: AppSpacing.md,
            left: AppSpacing.md,
            right: AppSpacing.md,
            child: DibujoPortada(
              svg: portadaSvg,
              rama: rama,
              codigoRama: pildora.rama?.codigo,
              alto: caja.maxHeight * 0.45,
            ),
          ),
        // Sin `Column` a la altura justa: con la letra grande el texto se
        // recorta por abajo en vez de desbordar.
        Positioned(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          bottom: AppSpacing.lg,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  caja.maxHeight * (conDibujo ? 0.45 : 1) -
                  (conDibujo ? 0 : AppSpacing.xl + AppSpacing.md),
            ),
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: _texto(context, rama, lineas: 5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _texto(BuildContext context, Color rama, {int? lineas}) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final tinta = sobreRama(rama);
    final rotulo = [
      ?pildora.rama?.nombre,
      l.pildoraMinutos(pildora.minutos),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rotulo, style: texto.labelLarge?.copyWith(color: tinta)),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          header: true,
          child: Text(
            conGancho ? pildora.gancho : pildora.titulo,
            maxLines: lineas,
            overflow: lineas == null ? null : TextOverflow.ellipsis,
            style: texto.headlineMedium?.copyWith(color: tinta),
          ),
        ),
        if (conGancho) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            pildora.titulo,
            maxLines: lineas == null ? null : 2,
            overflow: lineas == null ? null : TextOverflow.ellipsis,
            style: texto.bodyMedium?.copyWith(color: tinta),
          ),
        ],
      ],
    );
  }
}
