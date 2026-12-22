import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';
import '../theme/color_rama.dart';
import '../theme/icono_rama.dart';

/// Una píldora en una lista: el cuadro de su rama, el título y una línea de
/// detalle. La usan «Para leer» y la Biblioteca (dentro de una `ListaPildoras`).
class FilaPildora extends StatelessWidget {
  const FilaPildora({
    super.key,
    required this.pildora,
    required this.alTocar,
    this.conRama = false,
    this.accion,
    this.suelta = true,
  });

  final PildoraResumen pildora;
  final VoidCallback alTocar;

  /// Pone el nombre de la rama delante del detalle.
  final bool conRama;

  /// A la derecha; se toca aparte.
  final Widget? accion;

  /// Con `false` no pinta su superficie ni su margen: va dentro de una lista.
  final bool suelta;

  /// El lado del cuadro de la rama.
  static const double cuadro = 48;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final id = identidad(context);
    final texto = Theme.of(context).textTheme;
    final estado = pildora.estado;
    final minutos = l.pildoraMinutos(pildora.minutos);
    final faltaReto = estado == EstadoPildora.faltaReto;
    // Lo que oye TalkBack: el estado, aunque ya no se vea.
    final dicho = switch (estado) {
      EstadoPildora.nueva => minutos,
      EstadoPildora.enCola => l.estadoEnCola,
      EstadoPildora.faltaReto => l.estadoFaltaReto,
      EstadoPildora.hecha => l.estadoHecha,
      EstadoPildora.bloqueada => l.estadoBloqueada,
    };
    final rama = pildora.rama?.nombre ?? '';
    final visto = faltaReto
        ? l.estadoFaltaReto
        : conRama && rama.isNotEmpty
        ? '$rama · $minutos'
        : minutos;
    final bloqueada = estado == EstadoPildora.bloqueada;
    final colorRama = colorDeRama(context, pildora.rama?.color);
    final contenido = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          key: const ValueKey('fila_cuadro'),
          color: colorRama,
          shape: formaIdentidad(id, radio: id.radioSecundario),
          child: SizedBox(
            width: cuadro,
            height: cuadro,
            child: Icon(
              iconoDeRama(pildora.rama?.codigo),
              size: 24,
              color: sobreRama(colorRama),
            ),
          ),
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
              Text(
                visto,
                style: texto.bodySmall?.copyWith(
                  color: faltaReto ? t.pointsText : t.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final fila = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              excludeSemantics: true,
              label: '${pildora.titulo}, $dicho',
              onTap: alTocar,
              child: contenido,
            ),
          ),
          ?accion,
        ],
      ),
    );
    if (!suelta) {
      return InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: fila,
        ),
      );
    }
    return SuperficieIdentidad(
      onTap: alTocar,
      margen: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: fila,
    );
  }
}
