import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';

/// «¿Te aviso cuando toque?»: la tarjeta del fin de la primera vez, con su
/// «Ahora no» debajo. Con [ocupada] los dos botones esperan.
class TarjetaAvisos extends StatelessWidget {
  const TarjetaAvisos({
    super.key,
    this.hora,
    required this.acento,
    required this.alAceptar,
    required this.alRechazar,
    this.ocupada = false,
  });

  /// `HH:mm`; sin ella, el texto no la nombra.
  final String? hora;
  final Color acento;
  final VoidCallback alAceptar;
  final VoidCallback alRechazar;
  final bool ocupada;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SuperficieIdentidad(
          elegible: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: acento.withValues(alpha: 0.16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Icon(LucideIcons.bell, color: acento),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l.avisosTitulo,
                        style: letra.headlineSmall?.copyWith(color: t.text),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                hora == null ? l.avisosTextoSinHora : l.avisosTexto(hora!),
                style: letra.bodyLarge?.copyWith(color: t.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton(
                key: const ValueKey('avisos_si'),
                onPressed: ocupada ? null : alAceptar,
                child: Text(l.avisosSi),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          key: const ValueKey('avisos_no'),
          onPressed: ocupada ? null : alRechazar,
          child: Text(l.avisosNo),
        ),
      ],
    );
  }
}
