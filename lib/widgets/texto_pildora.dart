import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

/// Un texto de la píldora: párrafos, negrita y cursiva. Los enlaces no hacen
/// nada y una imagen de fuera no se baja.
class TextoPildora extends StatelessWidget {
  const TextoPildora(this.texto, {super.key, this.estilo, this.color});

  final String texto;

  /// Por defecto, `bodyLarge` con aire entre líneas.
  final TextStyle? estilo;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final base = (estilo ?? tema.textTheme.bodyLarge?.copyWith(height: 1.55))
        ?.copyWith(color: color ?? tokens(context).text);
    final titulo = base?.copyWith(fontWeight: FontWeight.w700);
    return MarkdownBody(
      data: texto,
      styleSheet: MarkdownStyleSheet.fromTheme(tema).copyWith(
        p: base,
        listBullet: base,
        strong: titulo,
        h1: titulo,
        h2: titulo,
        h3: titulo,
        blockSpacing: AppSpacing.md,
      ),
      imageBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }
}
