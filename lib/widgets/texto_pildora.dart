import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../theme/letra_lectura.dart';
import '../theme/papel.dart';

/// Un texto de la píldora: párrafos, negrita y cursiva. Los enlaces no hacen
/// nada y una imagen de fuera no se baja.
class TextoPildora extends StatelessWidget {
  const TextoPildora(this.texto, {super.key, this.estilo, this.color});

  final String texto;

  /// Por defecto, `LetraLectura.cuerpo`: Literata a 20.
  final TextStyle? estilo;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tinta = color ?? tintas(context).text;
    final base =
        estilo?.copyWith(color: tinta) ??
        LetraLectura.en(context, tinta).cuerpo;
    final negrita = variante(
      context,
      base,
      peso: FontWeight.w700,
      cursiva: false,
    );
    final cursiva = variante(context, base, cursiva: true);
    return MarkdownBody(
      data: texto,
      styleSheet: MarkdownStyleSheet.fromTheme(tema).copyWith(
        p: base,
        listBullet: base,
        strong: negrita,
        em: cursiva,
        h1: negrita,
        h2: negrita,
        h3: negrita,
        blockSpacing: AppSpacing.md,
        textAlign: WrapAlignment.start,
      ),
      imageBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }

  /// [base] en negrita o en cursiva, con el fichero que le toca a esa letra.
  ///
  /// Literata trae su negrita y su cursiva: basta `copyWith`. Una letra de
  /// `google_fonts` elige el fichero por el peso con el que se pide, así que
  /// un `copyWith(fontWeight:)` a secas cambiaría el número y seguiría
  /// pintando con el fichero regular: se pide otra vez por su nombre.
  @visibleForTesting
  static TextStyle variante(
    BuildContext context,
    TextStyle base, {
    FontWeight? peso,
    bool? cursiva,
  }) {
    final nuevo = base.copyWith(
      fontWeight: peso,
      fontStyle: cursiva == null
          ? null
          : (cursiva ? FontStyle.italic : FontStyle.normal),
    );
    // Las letras de las identidades no empaquetan cursiva (ver `pubspec.yaml`):
    // pedirla bajaría un fichero que no hay. Ahí, cursiva sintética.
    final familia = _familiaGoogle(context, base.fontFamily);
    if (familia == null || (cursiva ?? false)) return nuevo;
    return GoogleFonts.getFont(familia, textStyle: nuevo);
  }

  /// El nombre de Google Fonts de una letra de la identidad (el `fontFamily`
  /// de un estilo suyo lleva el peso pegado), o `null` si no es de ahí.
  static String? _familiaGoogle(BuildContext context, String? fontFamily) {
    if (fontFamily == null || fontFamily == LetraLectura.familia) return null;
    final id = identidad(context);
    for (final nombre in [id.fontDisplay, id.fontBody, ?id.fontNombres]) {
      if (fontFamily.startsWith(nombre.replaceAll(' ', ''))) return nombre;
    }
    return null;
  }
}
