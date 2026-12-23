import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/biblioteca.dart';
import 'celda_pildora.dart';

/// La colección de un subtema: «Farolas 4/12», la barra, las medallas, las suyas
/// y las que le faltan.
class ColeccionSubtema extends StatelessWidget {
  const ColeccionSubtema({
    super.key,
    required this.tema,
    required this.coleccion,
    required this.alAbrir,
    required this.alTapada,
    this.soloEstas,
  });

  final TemaColeccion tema;
  final Coleccion coleccion;
  final ValueChanged<Celda> alAbrir;
  final ValueChanged<Celda> alTapada;

  /// Con un filtro puesto: solo estas, sin barra, medallas ni tapadas.
  final List<Celda>? soloEstas;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    final cuenta = coleccion.cuenta;
    final suyas =
        soloEstas ??
        [
          for (final c in coleccion.celdas)
            if (c.estado != EstadoCelda.tapada) c,
        ];
    final tapadas = [
      if (soloEstas == null)
        for (final c in coleccion.celdas)
          if (c.estado == EstadoCelda.tapada) c,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    cuenta.titulo,
                    style: letra.titleMedium?.copyWith(color: t.text),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${cuenta.leidas}/${cuenta.total}',
                semanticsLabel: l.bibliotecaCuenta(cuenta.leidas, cuenta.total),
                style: letra.titleMedium?.copyWith(color: t.text),
              ),
            ],
          ),
        ),
        if (soloEstas == null) ...[
          const SizedBox(height: AppSpacing.sm),
          ExcludeSemantics(
            child: BarraProgreso(
              valor: cuenta.total == 0 ? 0 : cuenta.leidas / cuenta.total,
            ),
          ),
          if (coleccion.medallas.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.ms),
            FilaMedallas(medallas: coleccion.medallas),
          ],
        ],
        if (suyas.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _suyas(context, suyas),
        ],
        if (tapadas.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final c in tapadas)
                CeldaTapada(
                  key: ValueKey('tapada_${c.id}'),
                  alTocar: () => alTapada(c),
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// Tres por fila; dos, con poco ancho o la letra grande.
  Widget _suyas(BuildContext context, List<Celda> celdas) => LayoutBuilder(
    builder: (context, caja) {
      const hueco = AppSpacing.ms;
      final letra = MediaQuery.textScalerOf(context).scale(1);
      final n = caja.maxWidth >= 270 * letra ? 3 : 2;
      final ancho = (caja.maxWidth - hueco * (n - 1)) / n;
      return Wrap(
        spacing: hueco,
        runSpacing: AppSpacing.md,
        children: [
          for (final c in celdas)
            SizedBox(
              // Un pelo menos: el redondeo no puede echar a la última.
              width: ancho - 0.01,
              child: CeldaPildora(
                key: ValueKey('celda_${c.id}'),
                celda: c,
                tema: tema,
                alTocar: () => alAbrir(c),
              ),
            ),
        ],
      );
    },
  );
}

/// El metal de cada cuarto: bronce, plata, oro y diamante.
Medalla medallaDeCuarto(int cuarto) => switch (cuarto) {
  1 => Medalla.bronce,
  2 => Medalla.plata,
  3 => Medalla.oro,
  _ => Medalla.diamante,
};

/// Las medallas de un subtema, con las píldoras que pide cada una.
class FilaMedallas extends StatelessWidget {
  const FilaMedallas({super.key, required this.medallas});

  final List<MedallaSubtema> medallas;

  @override
  Widget build(BuildContext context) {
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: AppLocalizations.of(context)!.bibliotecaMedallas(
        medallas.where((m) => m.conseguida).length,
        medallas.length,
      ),
      excludeSemantics: true,
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        children: [
          for (final m in medallas)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MedallaLogro(
                  key: ValueKey('medalla_${m.cuarto}'),
                  medalla: m.conseguida ? medallaDeCuarto(m.cuarto) : null,
                  lado: 40,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${m.pildoras}',
                  style: letra.labelMedium?.copyWith(
                    color: m.conseguida ? t.text : t.textMuted,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
