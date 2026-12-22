import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'color_rama.dart';

/// Los colores del papel sobre el que se lee. `tokens(context)` del core lee un
/// valor global y no se puede cambiar para una sola pantalla; esto lo hace para
/// lo que cuelga de él.
class EnPapel extends InheritedWidget {
  const EnPapel({super.key, required this.papel, required super.child});

  final TokensContextuales papel;

  /// El papel que hay por encima, si lo hay.
  static TokensContextuales? maybeDe(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EnPapel>()?.papel;

  @override
  bool updateShouldNotify(EnPapel old) => old.papel != papel;
}

/// Los colores con los que se pinta aquí: los del papel si hay uno por encima;
/// si no, los de la identidad (`tokens`).
TokensContextuales tintas(BuildContext context) =>
    EnPapel.maybeDe(context) ?? tokens(context);

/// Hay un papel por encima.
bool hayPapel(BuildContext context) => EnPapel.maybeDe(context) != null;

/// Fondo y tinta del papel de cada identidad. Un papel nuevo es una entrada
/// más aquí.
({Color bg, Color text}) _papelDe(FormaIdentidad forma) => switch (forma) {
  FormaIdentidad.glass => (
    bg: const Color(0xFF0D1524),
    text: const Color(0xFFE6E9EF),
  ),
  FormaIdentidad.chamfer => (
    bg: const Color(0xFF120C1F),
    text: const Color(0xFFECE6F4),
  ),
  FormaIdentidad.pill => (
    bg: const Color(0xFFFFFCF5),
    text: const Color(0xFF38242F),
  ),
};

/// Los de la identidad equipada con otro fondo y otra letra, y sus derivados
/// legibles encima. `primary` y `tinta` son los de la identidad: los botones no
/// cambian.
TokensContextuales papelAJuego() {
  final id = identidadEquipadaNotifier.value;
  final base = id.tokens;
  final (:bg, :text) = _papelDe(id.forma);
  final surface = Color.lerp(bg, text, 0.06)!;
  final surface2 = Color.lerp(bg, text, 0.12)!;
  final fondos = [bg, surface];
  return TokensContextuales(
    primary: base.primary,
    success: ajustarContraste(base.success, fondos, minimo: 3),
    streak: base.streak,
    points: base.points,
    bg: bg,
    surface: surface,
    surface2: surface2,
    text: text,
    textMuted: ajustarContraste(base.textMuted, fondos, minimo: 7),
    successText: ajustarContraste(base.successText, fondos),
    streakText: ajustarContraste(base.streakText, fondos),
    pointsText: ajustarContraste(base.pointsText, fondos),
    surfaceAlta: surface,
    inactivo: surface2,
    aroVacio: ajustarContraste(base.aroVacio, fondos, minimo: 3),
    tinta: base.tinta,
    primaryTrazo: ajustarContraste(base.primaryTrazo, fondos, minimo: 3),
    fondoNota: surface2,
    tintaExito: base.tintaExito,
  );
}

/// Un papel: lo pone por encima de [child] (`EnPapel`), con el tema de Material
/// de sus colores y el color liso de fondo.
class HojaPapel extends StatelessWidget {
  const HojaPapel({super.key, required this.papel, required this.child});

  final TokensContextuales papel;
  final Widget child;

  @override
  Widget build(BuildContext context) => EnPapel(
    papel: papel,
    child: Theme(
      data: AppTheme.deTema(papel),
      child: ColoredBox(color: papel.bg, child: child),
    ),
  );
}
