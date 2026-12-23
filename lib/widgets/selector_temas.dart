import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/temas.dart';
import '../theme/color_rama.dart';
import '../theme/icono_rama.dart';

/// Los temas con sus subtemas, cada uno con su casilla. Tocar un tema enciende
/// o apaga todos los suyos. No guarda nada ni tiene scroll: avisa de lo que
/// queda apagado, y quien lo monta no deja seguir sin ninguno encendido.
class SelectorTemas extends StatelessWidget {
  const SelectorTemas({
    super.key,
    required this.temas,
    required this.apagados,
    required this.alCambiar,
  });

  final List<Tema> temas;

  /// Los ids de los subtemas apagados.
  final Set<int> apagados;
  final ValueChanged<Set<int>> alCambiar;

  void _cambiar(Iterable<int> ids, {required bool encender}) => alCambiar(
    encender ? apagados.difference(ids.toSet()) : {...apagados, ...ids},
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final t in temas) _tema(context, t)],
  );

  Widget _tema(BuildContext context, Tema tema) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final id = identidad(context);
    final letra = Theme.of(context).textTheme;
    final color = colorDeRama(context, tema.color);
    final ids = tema.subtemas.map((s) => s.id);
    final encendidos = ids.where((i) => !apagados.contains(i)).length;
    final todos = encendidos == tema.subtemas.length;
    return SuperficieIdentidad(
      elegible: true,
      margen: const EdgeInsets.only(bottom: AppSpacing.sm),
      relleno: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        children: [
          _Casilla(
            key: ValueKey('tema_${tema.id}'),
            // A medias: ni todos ni ninguno.
            valor: todos
                ? true
                : encendidos == 0
                ? false
                : null,
            alTocar: () => _cambiar(ids, encender: !todos),
            hijo: Row(
              children: [
                // Con la letra muy grande, el sitio es del nombre.
                if (MediaQuery.textScalerOf(context).scale(1) <= 1.5) ...[
                  Material(
                    color: color,
                    shape: formaIdentidad(id, radio: id.radioSecundario),
                    child: SizedBox.square(
                      dimension: 40,
                      child: Icon(
                        iconoDeRama(tema.codigo),
                        size: 22,
                        color: sobreRama(color),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.ms),
                ],
                Expanded(
                  child: Text(
                    tema.nombre,
                    style: letra.titleMedium?.copyWith(color: t.text),
                  ),
                ),
              ],
            ),
          ),
          for (final s in tema.subtemas)
            _Casilla(
              key: ValueKey('subtema_${s.id}'),
              valor: !apagados.contains(s.id),
              alTocar: () =>
                  _cambiar([s.id], encender: apagados.contains(s.id)),
              hijo: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.cuenta.titulo,
                    style: letra.bodyLarge?.copyWith(color: t.text),
                  ),
                  Text(
                    l.temasPildoras(s.cuenta.total),
                    style: letra.bodySmall?.copyWith(color: t.textMuted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Una fila que se toca entera, con su casilla a la derecha. TalkBack la lee
/// como una sola casilla.
class _Casilla extends StatelessWidget {
  const _Casilla({
    super.key,
    required this.valor,
    required this.alTocar,
    required this.hijo,
  });

  final bool? valor;
  final VoidCallback alTocar;
  final Widget hijo;

  @override
  Widget build(BuildContext context) {
    final t = tokens(context);
    return MergeSemantics(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.md,
              right: AppSpacing.sm,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: hijo,
                    ),
                  ),
                  Checkbox(
                    tristate: true,
                    value: valor,
                    activeColor: t.primary,
                    checkColor: sobreRama(t.primary),
                    side: BorderSide(color: t.textMuted, width: 1.5),
                    onChanged: (_) => alTocar(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
