import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'papel.dart';

/// El contraste entre dos colores opacos, como lo mide WCAG (de 1 a 21).
double contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// [color] aclarado u oscurecido, sin cambiar de tono, hasta llegar a [minimo]
/// sobre todos los [fondos]. Si ya llega, el mismo.
Color ajustarContraste(Color color, List<Color> fondos, {double minimo = 4.5}) {
  double peor(Color c) => fondos.map((f) => contraste(c, f)).reduce(math.min);
  final paso = peor(Colors.white) >= peor(Colors.black) ? 0.01 : -0.01;
  final hsl = HSLColor.fromColor(color);
  var luz = hsl.lightness;
  var ajustado = color;
  // Cien pasos de 0,01: como mucho, hasta el blanco o el negro.
  for (var i = 0; i < 100 && peor(ajustado) < minimo; i++) {
    luz = (luz + paso).clamp(0.0, 1.0);
    ajustado = hsl.withLightness(luz).toColor();
  }
  return ajustado;
}

/// El color de una rama (`#RRGGBB`) para escribir, trazar o rellenar en la
/// identidad equipada (o en el papel, si lo hay): [minimo] (4,5:1) sobre el
/// fondo y sobre las tarjetas. Sin color, o si no se entiende, el acento.
Color colorDeRama(BuildContext context, String? hex, {double minimo = 4.5}) {
  final t = tintas(context);
  return ajustarContraste(_colorDe(hex) ?? t.primary, [
    t.bg,
    t.surface,
  ], minimo: minimo);
}

Color? _colorDe(String? hex) {
  final limpio = (hex ?? '').replaceFirst('#', '').trim();
  final valor = limpio.length == 6 ? int.tryParse(limpio, radix: 16) : null;
  return valor == null ? null : Color(0xFF000000 | valor);
}

/// El fondo de una escena sobre un papel claro. Las escenas se dibujan para la
/// noche: llevan cajas oscuras con la letra clara encima.
const Color fondoEscena = Color(0xFF0D1524);

/// Con qué se pinta una escena que se cuenta por pasos: siempre en su noche, sea
/// cual sea el papel. Las hechas con código tapan con ella, y así todas las de la
/// app se ven iguales. [enmarcada], si esa noche no es la del papel.
({bool enmarcada, ColoresDibujo colores}) escenaDe(
  BuildContext context,
  String? hexRama,
) {
  final t = tintas(context);
  const fondos = [fondoEscena];
  return (
    enmarcada: t.bg != fondoEscena,
    colores: ColoresDibujo(
      texto: const Color(0xFFE6E9EF),
      acento: ajustarContraste(_colorDe(hexRama) ?? t.primary, fondos),
      exito: ajustarContraste(AppColors.verdeEsmeralda, fondos),
    ),
  );
}

/// La letra que va encima de [rama] cuando es relleno: 4,5:1 como poco. Con un
/// color claro, el mismo tono casi negro; con uno oscuro, blanco.
Color sobreRama(Color rama) {
  final oscuro = HSLColor.fromColor(rama).withLightness(0.06).toColor();
  if (contraste(oscuro, rama) >= 4.5) return oscuro;
  return contraste(Colors.white, rama) >= contraste(Colors.black, rama)
      ? Colors.white
      : Colors.black;
}

/// El disco sobre el que va el dibujo de la portada: siempre claro, para que la
/// línea del dibujo sea oscura. Sus rellenos son claros: con la línea blanca se
/// borrarían.
Color discoDeRama(Color rama) => Color.lerp(rama, Colors.white, 0.8)!;

/// Los tres colores con los que se dibuja una píldora: la app cambia por ellos
/// los del fichero.
@immutable
class ColoresDibujo {
  const ColoresDibujo({
    required this.texto,
    required this.acento,
    required this.exito,
  });

  /// Sobre el fondo de la pantalla.
  factory ColoresDibujo.pagina(BuildContext context, Color rama) {
    final t = tintas(context);
    return ColoresDibujo(texto: t.text, acento: rama, exito: t.success);
  }

  /// Sobre el disco de la portada. Son figuras, no letra: 3:1.
  factory ColoresDibujo.portada(Color rama) {
    final disco = discoDeRama(rama);
    final fondos = [disco];
    return ColoresDibujo(
      texto: sobreRama(disco),
      acento: ajustarContraste(rama, fondos, minimo: 3),
      exito: ajustarContraste(AppColors.verdeEsmeralda, fondos, minimo: 3),
    );
  }

  final Color texto;
  final Color acento;
  final Color exito;
}
