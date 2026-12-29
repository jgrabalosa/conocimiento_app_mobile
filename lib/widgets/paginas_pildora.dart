import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';
import '../models/texto_tarjeta.dart';
import '../theme/color_rama.dart';
import '../theme/letra_lectura.dart';
import '../theme/papel.dart';
import 'dibujo_portada.dart';
import 'nori_dice.dart';
import 'texto_pildora.dart';
import 'visual_animado.dart';
import 'visual_pildora.dart';

/// La portada: el color de la rama arriba, con el dibujo, el gancho en grande
/// y el título en pequeño, y debajo Nori con su frase. No hace scroll.
class PortadaPildora extends StatelessWidget {
  const PortadaPildora({
    super.key,
    required this.pildora,
    required this.rama,
    required this.cabecera,
    required this.alto,
    this.activa = true,
  });

  /// Es la que se está viendo.
  final bool activa;

  final PildoraCompleta pildora;
  final Color rama;

  /// Cerrar y las acciones: van dentro del color.
  final Widget cabecera;

  /// El alto de la pantalla: el dibujo se lleva un tercio, como mucho.
  final double alto;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final id = identidad(context);
    final texto = Theme.of(context).textTheme;
    final encima = sobreRama(rama);
    final r = pildora.resumen;
    final apertura = pildora.tarjetas
        .where((t) => t.tipo == TipoTarjeta.noriApertura)
        .firstOrNull;
    final svg = apertura?.visualSvg;
    final frase = apertura?.texto.trim() ?? '';
    // Sin gancho (no debería), el título hace de gancho.
    final gancho = r.gancho.trim().isEmpty ? r.titulo : r.gancho;
    final letra = MediaQuery.textScalerOf(context);
    final parte = alto < 620 || letra.scale(1) > 1.3 ? 0.2 : 0.3;
    return Column(
      // El color arriba, y Nori en medio de lo que quede.
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: BoxConstraints(minHeight: alto * 0.6),
          decoration: ShapeDecoration(color: rama, shape: _abajo(id)),
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cabecera,
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DibujoPortada(
                        svg: svg,
                        rama: rama,
                        codigoRama: r.rama?.codigo,
                        // Con poco sitio, cede para que Nori asome entero.
                        alto: math.min(250, math.max(96, alto * parte)),
                        animado: apertura?.visualAnimado,
                        activo: activa,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        [
                          ?r.rama?.nombre,
                          l.pildoraMinutos(r.minutos),
                        ].join(' · '),
                        style: estiloDato(context)?.copyWith(color: encima),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Semantics(
                        header: true,
                        child: Text(
                          gancho,
                          textScaler: escalaTitular(context),
                          style: texto.headlineLarge?.copyWith(
                            color: encima,
                            height: 1.15,
                          ),
                        ),
                      ),
                      if (gancho != r.titulo) ...[
                        const SizedBox(height: AppSpacing.ms),
                        Text(
                          r.titulo,
                          style: texto.labelLarge?.copyWith(color: encima),
                        ),
                      ],
                      if (pildora.autores.isNotEmpty)
                        Text(
                          _enumerar(l, pildora.autores),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: texto.bodyMedium?.copyWith(color: encima),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (frase.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: NoriDice(
              texto: frase,
              tamano: 144,
              enFila: true,
              enLaPildora: true,
            ),
          ),
        const SizedBox.shrink(),
      ],
    );
  }

  /// Las dos esquinas de abajo, como las hace la identidad.
  static ShapeBorder _abajo(IdentidadPaleta id) =>
      id.forma == FormaIdentidad.chamfer
      ? BeveledRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(id.chaflan),
          ),
        )
      : RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(id.radioHero),
          ),
        );

  /// «Ana, Bruno y Carla».
  static String _enumerar(AppLocalizations l, List<String> nombres) =>
      nombres.length == 1
      ? nombres.first
      : l.pildoraAutores(
          nombres.take(nombres.length - 1).join(', '),
          nombres.last,
        );
}

/// Una tarjeta de contenido: antetítulo (en el color de la rama), titular, el
/// dibujo y el texto. Con dibujo o sin él, el titular es el mismo.
class PaginaContenido extends StatelessWidget {
  const PaginaContenido({
    super.key,
    required this.tarjeta,
    required this.rama,
    this.altoVisual = 420,
    this.activa = true,
  });

  final Tarjeta tarjeta;
  final Color rama;
  final double altoVisual;

  /// Es la que se está viendo.
  final bool activa;

  @override
  Widget build(BuildContext context) {
    final leido = TextoTarjeta.leer(tarjeta.texto);
    final letra = Theme.of(context).textTheme;
    final t = tintas(context);
    final svg = tarjeta.visualSvg;
    final hueco = SizedBox(height: svg == null ? AppSpacing.lg : AppSpacing.ms);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (leido.antetitulo case final antetitulo?) ...[
          Text(
            antetitulo,
            style: LetraLectura.en(
              context,
              // 7:1 sobre el papel, que es letra pequeña.
              ajustarContraste(rama, [t.bg, t.surface], minimo: 7),
            ).antetitulo,
          ),
          SizedBox(height: svg == null ? AppSpacing.md : AppSpacing.sm),
        ],
        if (leido.titular case final titular?) ...[
          Semantics(
            header: true,
            child: Text(
              titular,
              style: LetraLectura.en(context, t.text).titular(
                letra.headlineLarge?.copyWith(color: t.text, height: 1.15),
              ),
            ),
          ),
          hueco,
        ],
        if (svg != null) ...[
          if (tarjeta.visualAnimado case final json?)
            VisualAnimado(
              json: json,
              quieto: VisualPildora(
                svg: svg,
                colores: ColoresDibujo.pagina(context, rama),
                altoMaximo: altoVisual,
              ),
              activo: activa,
              colores: ColoresDibujo.pagina(context, rama),
              altoMaximo: altoVisual,
            )
          else
            VisualPildora(
              svg: svg,
              colores: ColoresDibujo.pagina(context, rama),
              altoMaximo: altoVisual,
            ),
          hueco,
        ],
        if (leido.cuerpo.isNotEmpty) TextoPildora(leido.cuerpo),
      ],
    );
  }
}

/// La última: la idea sobre el color de la rama y, aparte, «Pruébalo hoy».
class PaginaFinal extends StatelessWidget {
  const PaginaFinal({
    super.key,
    required this.tarjeta,
    required this.rama,
    this.acciones = const [],
    this.entre,
  });

  final Tarjeta tarjeta;
  final Color rama;

  /// Las fuentes y compartir.
  final List<Widget> acciones;

  /// Entre la idea y «Pruébalo hoy» («¿Sigues ahí?»).
  final Widget? entre;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final letra = Theme.of(context).textTheme;
    final leido = TextoFinal.leer(tarjeta.texto);
    final encima = sobreRama(rama);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (leido.idea.isNotEmpty)
          DecoratedBox(
            decoration: ShapeDecoration(
              color: rama,
              shape: formaIdentidad(
                identidad(context),
                radio: identidad(context).radioHero,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.pildoraIdea,
                    style: letra.labelLarge?.copyWith(color: encima),
                  ),
                  const SizedBox(height: AppSpacing.ms),
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: letraMaximaTitular,
                    child: TextoPildora(
                      leido.idea,
                      // Una frase, en grande; si es más larga, que quepa.
                      estilo:
                          (leido.idea.length <= 120
                                  ? letra.headlineLarge
                                  : letra.headlineSmall)
                              ?.copyWith(height: 1.2),
                      color: encima,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (entre != null) ...[const SizedBox(height: AppSpacing.md), entre!],
        if (leido.aplicarlo case final aplicarlo?) ...[
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            header: true,
            child: Text(
              l.pildoraPruebalo,
              style: letra.titleMedium?.copyWith(color: tintas(context).text),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextoPildora(aplicarlo),
        ],
        if (acciones.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          // Lo que se lee del primero, a ras del texto: el botón trae su margen.
          Transform.translate(
            offset: const Offset(-AppSpacing.ms, 0),
            child: Wrap(spacing: AppSpacing.sm, children: acciones),
          ),
        ],
      ],
    );
  }
}
