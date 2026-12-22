import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n/app_localizations.dart';
import '../theme/color_rama.dart';

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// [svg] con los colores de la identidad: `#D9663F` es el acento de la rama y
/// `#27C76F`, el acierto. (`currentColor`, la letra, lo pone [VisualPildora].)
String colorearSvg(String svg, ColoresDibujo colores) => svg
    .replaceAll(RegExp('#D9663F', caseSensitive: false), _hex(colores.acento))
    .replaceAll(RegExp('#27C76F', caseSensitive: false), _hex(colores.exito));

/// El dibujo de una tarjeta, a todo el ancho y con un alto máximo. Si está
/// roto no se ve nada: el texto se entiende solo.
class VisualPildora extends StatelessWidget {
  const VisualPildora({
    super.key,
    required this.svg,
    required this.colores,
    this.altoMaximo = 420,
  });

  final String svg;
  final ColoresDibujo colores;
  final double altoMaximo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, hueco) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: altoMaximo),
      child: SvgPicture.string(
        colorearSvg(svg, colores),
        key: const ValueKey('pildora_visual'),
        width: hueco.maxWidth,
        theme: SvgTheme(currentColor: colores.texto),
        semanticsLabel: AppLocalizations.of(context)!.pildoraVisual,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    ),
  );
}
