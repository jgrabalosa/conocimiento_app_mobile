import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';

/// De dónde sale la píldora: las fuentes y los autores.
class HojaFuentes extends StatelessWidget {
  const HojaFuentes({super.key, required this.fuentes, required this.autores});

  final List<Fuente> fuentes;
  final List<String> autores;

  static Future<void> mostrar(
    BuildContext context, {
    required List<Fuente> fuentes,
    required List<String> autores,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => HojaFuentes(fuentes: fuentes, autores: autores),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final texto = Theme.of(context).textTheme;
    final apagado = texto.bodyMedium?.copyWith(color: t.textMuted);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(l.fuentesTitulo, style: texto.headlineSmall),
          ),
          if (fuentes.isEmpty && autores.isEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(l.fuentesVacio, style: apagado),
          ],
          for (final f in fuentes) ...[
            const SizedBox(height: AppSpacing.md),
            Text(f.titulo, style: texto.titleMedium),
            if (f.autor != null || f.anio != null)
              Text([?f.autor, ?f.anio?.toString()].join(' · '), style: apagado),
            if (f.url case final url?) SelectableText(url, style: apagado),
          ],
          if (autores.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(l.fuentesAutores, style: texto.titleMedium),
            Text(autores.join(' · '), style: apagado),
          ],
        ],
      ),
    );
  }
}
