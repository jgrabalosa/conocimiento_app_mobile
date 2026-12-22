import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';

/// Una píldora en una lista: el estado, el título y una línea de detalle. La
/// usan la ruta, «Para leer» y la Biblioteca.
class FilaPildora extends StatelessWidget {
  const FilaPildora({
    super.key,
    required this.pildora,
    required this.alTocar,
    this.conRama = false,
    this.accion,
  });

  final PildoraResumen pildora;
  final VoidCallback alTocar;

  /// Pone el nombre de la rama delante del detalle.
  final bool conRama;

  /// A la derecha; se toca aparte.
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final texto = Theme.of(context).textTheme;
    final estado = pildora.estado;
    final (icono, detalle) = switch (estado) {
      EstadoPildora.nueva => (
        LucideIcons.circle,
        l.pildoraMinutos(pildora.minutos),
      ),
      EstadoPildora.enCola => (LucideIcons.bookmarkPlus, l.estadoEnCola),
      EstadoPildora.faltaReto => (LucideIcons.circleAlert, l.estadoFaltaReto),
      EstadoPildora.hecha => (LucideIcons.circleCheckBig, l.estadoHecha),
      EstadoPildora.bloqueada => (LucideIcons.lock, l.estadoBloqueada),
    };
    final rama = pildora.rama?.nombre ?? '';
    final linea = conRama && rama.isNotEmpty ? '$rama · $detalle' : detalle;
    final bloqueada = estado == EstadoPildora.bloqueada;
    final contenido = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icono,
          size: 20,
          color: estado == EstadoPildora.hecha ? t.success : t.textMuted,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pildora.titulo,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: texto.titleMedium?.copyWith(
                  color: bloqueada ? t.textMuted : null,
                ),
              ),
              Text(linea, style: texto.bodySmall?.copyWith(color: t.textMuted)),
            ],
          ),
        ),
      ],
    );
    return SuperficieIdentidad(
      onTap: alTocar,
      margen: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                excludeSemantics: true,
                label: '${pildora.titulo}, $detalle',
                onTap: alTocar,
                child: contenido,
              ),
            ),
            ?accion,
          ],
        ),
      ),
    );
  }
}
