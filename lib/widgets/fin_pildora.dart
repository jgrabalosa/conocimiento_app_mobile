import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../theme/letra_lectura.dart';
import '../models/premio.dart';
import '../models/temas.dart';
import 'coleccion_subtema.dart';

/// El final de una píldora: Nori, lo ganado, cómo va su subtema y por dónde
/// seguir. Ocupa la pantalla; los botones, siempre a la vista.
class FinPildora extends StatelessWidget {
  const FinPildora({
    super.key,
    required this.titulo,
    this.texto,
    this.estadoNori = 'exultante',
    this.premio = const Premio(),
    this.racha = 0,
    this.subtema,
    this.medallas = const [],
    this.logrosMedallas = const [],
    this.alVerLogro,
    this.hanSalido = false,
    this.diasRetos = const [],
    this.pregunta,
    required this.acento,
    required this.alOtra,
    required this.alBiblioteca,
  });

  final String titulo;
  final String? texto;
  final String estadoNori;

  /// Lo de la lectura y lo del reto, sumado.
  final Premio premio;

  /// Los días seguidos que lleva. Con uno no se dice nada: aún no es racha.
  final int racha;

  /// Cómo va su subtema: «Farolas 4/12».
  final CuentaSubtema? subtema;

  /// Los cuartos ganados ahora, de 1 a 4.
  final List<int> medallas;

  /// El código de logro de cada una, en el mismo orden.
  final List<String> logrosMedallas;

  /// Al tocar una medalla, con su código: abre Logros en ella.
  final ValueChanged<String>? alVerLogro;

  /// Con esta le salen píldoras nuevas en Match.
  final bool hanSalido;

  /// Dentro de cuántos días vuelve cada reto. Vacío: no se dice nada.
  final List<int> diasRetos;

  /// Una pregunta a la que contestar antes de seguir (la tarjeta de los
  /// avisos). Con ella, en lugar de la agenda y los botones.
  final Widget? pregunta;

  /// El color de la rama.
  final Color acento;

  /// A Match, a por otra.
  final VoidCallback? alOtra;
  final VoidCallback? alBiblioteca;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  children: [
                    ExcludeSemantics(
                      // Lo ganado puede hacerle crecer aquí mismo.
                      child: ValueListenableBuilder<String?>(
                        valueListenable: faseMascotaNotifier,
                        builder: (context, fase, _) => MascotaAnimadaViva(
                          fase: fase ?? 'CRIA',
                          estado: estadoNori,
                          // Más pequeño con una pregunta, para que quepa sin
                          // bajar, o con la letra grande.
                          tamano:
                              pregunta == null &&
                                  MediaQuery.textScalerOf(context).scale(1) <=
                                      1.3
                              ? 180
                              : 120,
                          vestida: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      header: true,
                      child: Text(
                        titulo,
                        textAlign: TextAlign.center,
                        textScaler: escalaTitular(context),
                        style: letra.headlineLarge?.copyWith(
                          color: t.text,
                          height: 1.15,
                        ),
                      ),
                    ),
                    if (texto case final texto?) ...[
                      const SizedBox(height: AppSpacing.ms),
                      Text(
                        texto,
                        textAlign: TextAlign.center,
                        style: letra.bodyLarge?.copyWith(color: t.textMuted),
                      ),
                    ],
                    if (!premio.vacio) ...[
                      const SizedBox(height: AppSpacing.md),
                      LineaGanado(
                        monedas: premio.monedas,
                        xp: premio.xp,
                        estilo: letra.titleMedium?.copyWith(
                          color: t.pointsText,
                        ),
                        ladoMoneda: 20,
                      ),
                    ],
                    if (premio.topeAlcanzado) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l.retoTope,
                        textAlign: TextAlign.center,
                        style: letra.bodyLarge?.copyWith(color: t.textMuted),
                      ),
                    ],
                    if (racha > 1) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _racha(l, t, letra),
                    ],
                    if (subtema case final subtema?) ...[
                      const SizedBox(height: AppSpacing.md),
                      _subtema(l, t, letra, subtema),
                    ],
                    if (pregunta case final pregunta?) ...[
                      const SizedBox(height: AppSpacing.md),
                      pregunta,
                    ] else if (diasRetos.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      _agenda(l, t, letra),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (pregunta == null)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton(
                  key: const ValueKey('fin_otra'),
                  onPressed: alOtra,
                  child: Text(l.finOtra),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  key: const ValueKey('fin_biblioteca'),
                  onPressed: alBiblioteca,
                  child: Text(l.navBiblioteca),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// «3 días seguidos».
  Widget _racha(AppLocalizations l, TokensContextuales t, TextTheme letra) =>
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.flame, size: 20, color: t.points),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              l.finRacha(racha),
              key: const ValueKey('fin_racha'),
              style: letra.bodyLarge?.copyWith(color: t.text),
            ),
          ),
        ],
      );

  /// La cuenta con su barra, las medallas ganadas ahora y si salen nuevas.
  Widget _subtema(
    AppLocalizations l,
    TokensContextuales t,
    TextTheme letra,
    CuentaSubtema s,
  ) => Column(
    children: [
      Text(
        l.subtemaCuenta(s.titulo, s.leidas, s.total),
        textAlign: TextAlign.center,
        semanticsLabel: '${s.titulo}: ${l.bibliotecaCuenta(s.leidas, s.total)}',
        style: letra.titleMedium?.copyWith(color: t.text),
      ),
      const SizedBox(height: AppSpacing.sm),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: ExcludeSemantics(
          child: BarraProgreso(valor: s.total == 0 ? 0 : s.leidas / s.total),
        ),
      ),
      for (final (i, cuarto) in medallas.indexed) ...[
        const SizedBox(height: AppSpacing.md),
        _FilaMedalla(
          cuarto: cuarto,
          alTocar: switch (alVerLogro) {
            final ver? when i < logrosMedallas.length => () => ver(
              logrosMedallas[i],
            ),
            _ => null,
          },
        ),
      ],
      if (hanSalido) ...[
        const SizedBox(height: AppSpacing.md),
        Text(
          l.finHanSalido(s.titulo),
          textAlign: TextAlign.center,
          style: letra.bodyLarge?.copyWith(color: t.textMuted),
        ),
      ],
    ],
  );

  Widget _agenda(AppLocalizations l, TokensContextuales t, TextTheme letra) =>
      SuperficieIdentidad(
        elegible: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.finRetosTitulo,
              style: letra.labelLarge?.copyWith(color: acento),
            ),
            for (final (i, dias) in diasRetos.indexed) ...[
              Divider(color: t.inactivo, height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      i == 0 ? l.finUnReto : l.finOtroReto,
                      style: letra.bodyLarge?.copyWith(color: t.text),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      dias <= 1 ? l.finManana : l.finDias(dias),
                      textAlign: TextAlign.end,
                      style: letra.titleMedium?.copyWith(color: t.text),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
}

/// Una medalla ganada ahora. Se celebra, como todo logro, con su aviso; aquí
/// queda a la vista y, al tocarla, lleva a Logros.
class _FilaMedalla extends StatelessWidget {
  const _FilaMedalla({required this.cuarto, required this.alTocar});

  final int cuarto;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final id = identidad(context);
    return MergeSemantics(
      child: Semantics(
        button: alTocar != null,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: ValueKey('fin_ver_medalla_$cuarto'),
            onTap: alTocar,
            customBorder: formaIdentidad(id, radio: id.radioSecundario),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MedallaLogro(
                    key: ValueKey('fin_medalla_$cuarto'),
                    medalla: medallaDeCuarto(cuarto),
                    lado: 56,
                  ),
                  const SizedBox(width: AppSpacing.ms),
                  Flexible(
                    child: Text(
                      switch (medallaDeCuarto(cuarto)) {
                        Medalla.bronce => l.finMedallaBronce,
                        Medalla.plata => l.finMedallaPlata,
                        Medalla.oro => l.finMedallaOro,
                        Medalla.diamante => l.finMedallaDiamante,
                      },
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(color: t.text),
                    ),
                  ),
                  if (alTocar != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 20,
                      color: t.textMuted,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
