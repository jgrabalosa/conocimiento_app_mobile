import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/biblioteca.dart';

/// De qué tema se mira la Biblioteca. Devuelve lo elegido, con `id: null` para
/// todos, o `null` si se cierra sin elegir.
Future<({int? id})?> mostrarHojaTema(
  BuildContext context, {
  required List<TemaColeccion> temas,
  required int? elegido,
}) {
  final id = identidad(context);
  return showModalBottomSheet<({int? id})>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: tokens(context).surface,
    shape: formaIdentidad(id, radio: id.radioHero),
    builder: (context) {
      final l = AppLocalizations.of(context)!;
      Widget opcion(String clave, String titulo, int? tema) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: OpcionElegible(
          key: ValueKey(clave),
          titulo: titulo,
          elegida: tema == elegido,
          alPulsar: () => Navigator.of(context).pop((id: tema)),
        ),
      );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l.bibliotecaTemaElegir,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: tokens(context).text,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              opcion('tema_todos', l.bibliotecaTemas, null),
              for (final t in temas) opcion('tema_${t.id}', t.nombre, t.id),
            ],
          ),
        ),
      );
    },
  );
}
