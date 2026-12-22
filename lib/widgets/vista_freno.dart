import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import 'nori_dice.dart';

/// El freno: hay retos atrasados y no se abre una píldora nueva. Dice cuántos
/// hay que contestar, nunca «todos». No sabe de red ni navega.
class VistaFreno extends StatelessWidget {
  const VistaFreno({
    super.key,
    required this.faltan,
    required this.alResponder,
    required this.alVolver,
  });

  /// Lo dice el servidor. Con 0 (no lo ha dicho), el texto va sin cifra.
  final int faltan;
  final VoidCallback alResponder;
  final VoidCallback alVolver;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: NoriDice(
            texto: l.frenoTexto(faltan),
            tamano: 160,
            debajo: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton(
                  key: const ValueKey('freno_responder'),
                  onPressed: alResponder,
                  child: Text(l.frenoResponder),
                ),
                TextButton(
                  key: const ValueKey('freno_volver'),
                  onPressed: alVolver,
                  child: Text(l.pildoraVolver),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l.frenoLeidas,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens(context).textMuted,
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
