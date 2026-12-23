import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/biblioteca.dart';
import '../models/temas.dart';

/// Qué es una tapada y cómo se consigue. `true` si quiere ir a buscarla.
Future<bool> mostrarHojaTapada(
  BuildContext context, {
  required Celda celda,
  required CuentaSubtema subtema,
}) async {
  final id = identidad(context);
  final buscar = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: tokens(context).surface,
    shape: formaIdentidad(id, radio: id.radioHero),
    builder: (context) {
      final l = AppLocalizations.of(context)!;
      final t = tokens(context);
      final letra = Theme.of(context).textTheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l.tapadaTitulo,
                  style: letra.headlineSmall?.copyWith(color: t.text),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                celda.abierta
                    ? l.tapadaAbierta(subtema.titulo)
                    : l.tapadaCerrada(subtema.titulo),
                style: letra.bodyMedium?.copyWith(color: t.textMuted),
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                key: const ValueKey('tapada_buscar'),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  celda.abierta
                      ? l.tapadaBuscar
                      : l.tapadaBuscarOtras(subtema.titulo),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  return buscar ?? false;
}
