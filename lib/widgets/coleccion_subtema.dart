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
    required this.alVerLogro,
    this.soloEstas,
  });

  final TemaColeccion tema;
  final Coleccion coleccion;
  final ValueChanged<Celda> alAbrir;
  final ValueChanged<Celda> alTapada;

  /// Con el código de la medalla tocada: abre Logros en ella.
  final ValueChanged<String> alVerLogro;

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
            FilaMedallas(medallas: coleccion.medallas, alVerLogro: alVerLogro),
          ],
        ],
        if (suyas.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _suyas(context, suyas),
        ],
        if (tapadas.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          // Las que quepan por fila, de un borde al otro.
          LayoutBuilder(
            builder: (context, caja) {
              const lado = CeldaTapada.lado;
              final n =
                  ((caja.maxWidth + AppSpacing.xs) / (lado + AppSpacing.xs))
                      .floor();
              return Wrap(
                spacing: n < 2
                    ? 0
                    : (caja.maxWidth - lado * n) / (n - 1) - 0.01,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final c in tapadas)
                    CeldaTapada(
                      key: ValueKey('tapada_${c.id}'),
                      alTocar: () => alTapada(c),
                    ),
                ],
              );
            },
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

/// El nombre del metal de una medalla, el del core: «bronce».
String nombreDeMetal(BuildContext context, Medalla medalla) {
  final core = NordayCoreLocalizations.of(context)!;
  return switch (medalla) {
    Medalla.bronce => core.medallaBronce,
    Medalla.plata => core.medallaPlata,
    Medalla.oro => core.medallaOro,
    Medalla.diamante => core.medallaDiamante,
  };
}

/// Las medallas de un subtema, con las píldoras que pide cada una. Al tocar una
/// se abre Logros en ella.
class FilaMedallas extends StatelessWidget {
  const FilaMedallas({
    super.key,
    required this.medallas,
    required this.alVerLogro,
  });

  final List<MedallaSubtema> medallas;
  final ValueChanged<String> alVerLogro;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.xs,
    children: [for (final m in medallas) _medalla(context, m)],
  );

  Widget _medalla(BuildContext context, MedallaSubtema m) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final id = identidad(context);
    final medalla = medallaDeCuarto(m.cuarto);
    final metal = nombreDeMetal(context, medalla);
    final logro = m.logro;
    final alTocar = logro == null ? null : () => alVerLogro(logro);
    return Semantics(
      container: true,
      button: alTocar != null,
      label: m.conseguida
          ? l.bibliotecaMedalla(metal)
          : l.bibliotecaMedallaFalta(metal, m.pildoras),
      onTap: alTocar,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: ValueKey('ver_medalla_${m.cuarto}'),
          onTap: alTocar,
          customBorder: formaIdentidad(id, radio: id.radioSecundario),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MedallaLogro(
                  key: ValueKey('medalla_${m.cuarto}'),
                  medalla: m.conseguida ? medalla : null,
                  lado: 40,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${m.pildoras}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: m.conseguida ? t.text : t.textMuted,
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
