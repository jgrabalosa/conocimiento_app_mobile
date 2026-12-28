import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';
import 'texto_pildora.dart';

/// De dónde sale la píldora: qué viene de dónde, las fuentes y los autores.
class HojaFuentes extends StatelessWidget {
  const HojaFuentes({
    super.key,
    required this.fuentes,
    required this.autores,
    this.texto,
  });

  final List<Fuente> fuentes;
  final List<String> autores;

  /// `TextoFinal.deDonde`.
  final String? texto;

  static Future<void> mostrar(
    BuildContext context, {
    required List<Fuente> fuentes,
    required List<String> autores,
    String? texto,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        HojaFuentes(fuentes: fuentes, autores: autores, texto: texto),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    final apagado = letra.bodyMedium?.copyWith(color: t.textMuted);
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
            child: Text(l.fuentesTitulo, style: letra.headlineSmall),
          ),
          if (texto case final texto?) ...[
            const SizedBox(height: AppSpacing.md),
            TextoPildora(texto, estilo: letra.bodyLarge),
          ],
          if (fuentes.isEmpty && autores.isEmpty && texto == null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(l.fuentesVacio, style: apagado),
          ],
          for (final f in fuentes) ...[
            const SizedBox(height: AppSpacing.md),
            Text(f.titulo, style: letra.titleMedium),
            if (f.autor != null || f.anio != null)
              Text([?f.autor, ?f.anio?.toString()].join(' · '), style: apagado),
            if (f.url case final url?) SelectableText(url, style: apagado),
          ],
          if (autores.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(l.fuentesAutores, style: letra.titleMedium),
            Text(autores.join(' · '), style: apagado),
          ],
        ],
      ),
    );
  }
}
