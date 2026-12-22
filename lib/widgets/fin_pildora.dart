import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/premio.dart';

/// El final de una píldora: Nori, lo ganado, cuándo vuelve lo leído y por
/// dónde seguir. Ocupa la pantalla; los botones, siempre a la vista.
class FinPildora extends StatelessWidget {
  const FinPildora({
    super.key,
    required this.titulo,
    this.texto,
    this.estadoNori = 'exultante',
    this.premio = const Premio(),
    this.diasRetos = const [],
    this.pregunta,
    required this.acento,
    this.alSiguiente,
    required this.alVolver,
  });

  final String titulo;
  final String? texto;
  final String estadoNori;

  /// Lo de la lectura y lo del reto, sumado.
  final Premio premio;

  /// Dentro de cuántos días vuelve cada reto. Vacío: no se dice nada.
  final List<int> diasRetos;

  /// Una pregunta a la que contestar antes de seguir (la tarjeta de los
  /// avisos). Con ella, en lugar de la agenda y los botones.
  final Widget? pregunta;

  /// El color de la rama.
  final Color acento;

  /// `null`: no hay otra, y el botón no sale.
  final VoidCallback? alSiguiente;
  final VoidCallback alVolver;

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
                          tamano: 200,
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
                if (alSiguiente != null) ...[
                  ElevatedButton(
                    key: const ValueKey('fin_siguiente'),
                    onPressed: alSiguiente,
                    child: Text(l.finSiguiente),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                OutlinedButton(
                  key: const ValueKey('fin_volver'),
                  onPressed: alVolver,
                  child: Text(l.finVolver),
                ),
              ],
            ),
          ),
      ],
    );
  }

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
