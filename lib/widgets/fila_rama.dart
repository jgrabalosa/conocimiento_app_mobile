import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../models/categoria_conocimiento.dart';

/// Encendida y apagada: los literales que viajan en
/// `PreferenciaCategoria.estado`. El servidor admite también `NEUTRAL` (sin
/// elegir), que la app ya no manda y pinta apagada.
const String estadoQuiere = 'QUIERE';
const String estadoNoQuiere = 'NO_QUIERE';

/// Una rama con su interruptor. No guarda nada: avisa del cambio.
class FilaRama extends StatelessWidget {
  const FilaRama({
    super.key,
    required this.rama,
    required this.activa,
    required this.alCambiar,
  });

  final CategoriaConocimiento rama;
  final bool activa;
  final ValueChanged<bool> alCambiar;

  @override
  Widget build(BuildContext context) {
    final t = tokens(context);
    final textos = Theme.of(context).textTheme;
    final color = colorDeCategoria(rama.color, t);
    final descripcion = rama.descripcion;
    return MergeSemantics(
      child: SuperficieIdentidad(
        margen: const EdgeInsets.only(bottom: AppSpacing.sm),
        relleno: const EdgeInsets.all(AppSpacing.md),
        elegible: true,
        onTap: () => alCambiar(!activa),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: iconoDeCategoria(rama.icono, color),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rama.nombre,
                    style: textos.titleMedium?.copyWith(color: t.text),
                  ),
                  if (descripcion != null && descripcion.isNotEmpty)
                    Text(
                      descripcion,
                      style: textos.bodySmall?.copyWith(color: t.textMuted),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Switch.adaptive(value: activa, onChanged: alCambiar),
          ],
        ),
      ),
    );
  }
}

/// El backend manda el color como hex (`#27C76F`). Si viene a null o no
/// parsea, el color de la paleta equipada: nunca una tarjeta sin color.
Color colorDeCategoria(String? hex, TokensContextuales t) {
  if (hex == null) return t.primary;
  final limpio = hex.replaceFirst('#', '').trim();
  final valor = int.tryParse(
    limpio.length == 6 ? 'FF$limpio' : limpio,
    radix: 16,
  );
  return valor == null ? t.primary : Color(valor);
}

/// El icono llega como emoji, igual que en las categorías de Hábitos, no como
/// nombre de Lucide: se pinta tal cual, como texto.
///
/// El respaldo es [LucideIcons.shapes], y cubre dos casos: que no venga nada,
/// y que venga algo que claramente no es un emoji —todo ASCII, por ejemplo un
/// nombre suelto—. Mejor un icono genérico que una palabra descolocada dentro
/// del recuadro de color.
Widget iconoDeCategoria(String? icono, Color color) {
  final limpio = icono?.trim() ?? '';
  final esEmoji = limpio.isNotEmpty && limpio.runes.any((r) => r > 0x7F);
  return esEmoji
      ? Text(limpio, style: const TextStyle(fontSize: 20))
      : Icon(LucideIcons.shapes, size: 20, color: color);
}
