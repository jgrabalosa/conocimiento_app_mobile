import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../services/ajustes_lectura.dart';
import 'color_rama.dart';

/// Los colores del papel sobre el que se lee. `tokens(context)` del core lee un
/// valor global y no se puede cambiar para una sola pantalla; esto lo hace para
/// lo que cuelga de él.
class EnPapel extends InheritedWidget {
  const EnPapel({
    super.key,
    required this.papel,
    this.factor = 1,
    required super.child,
  });

  final TokensContextuales papel;

  /// Cuánto se agranda la letra de lectura (`AjustesLectura.factor`).
  final double factor;

  /// El papel que hay por encima, si lo hay.
  static TokensContextuales? maybeDe(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EnPapel>()?.papel;

  /// El factor de la letra de lectura que hay por encima; 1 si no hay papel.
  static double factorDe(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EnPapel>()?.factor ?? 1;

  @override
  bool updateShouldNotify(EnPapel old) =>
      old.papel != papel || old.factor != factor;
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
  final (:bg, :text) = _papelDe(id.forma);
  return _derivar(id.tokens, bg: bg, text: text);
}

/// El papel de [papel] sobre la identidad equipada. `aJuego` es el de siempre;
/// los otros tres llevan sus colores, y lo demás se deriva igual.
TokensContextuales papelDe(Papel papel) {
  final base = identidadEquipadaNotifier.value.tokens;
  return switch (papel) {
    Papel.aJuego => papelAJuego(),
    Papel.claro => _derivar(
      base,
      bg: const Color(0xFFFAF8F4),
      text: const Color(0xFF1C1C1E),
      textMuted: const Color(0xFF4E4E54),
      surface: const Color(0xFFFFFFFF),
    ),
    Papel.sepia => _derivar(
      base,
      bg: const Color(0xFFF3E8D2),
      text: const Color(0xFF392D20),
      textMuted: const Color(0xFF55472F),
      surface: const Color(0xFFFBF3E2),
    ),
    Papel.oscuro => _derivar(
      base,
      bg: const Color(0xFF14161C),
      text: const Color(0xFFE6E1D8),
      textMuted: const Color(0xFFB4AFA6),
      surface: const Color(0xFF22252E),
    ),
  };
}

TokensContextuales _derivar(
  TokensContextuales base, {
  required Color bg,
  required Color text,
  Color? textMuted,
  Color? surface,
}) {
  surface ??= Color.lerp(bg, text, 0.06)!;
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
    textMuted: textMuted ?? ajustarContraste(base.textMuted, fondos, minimo: 7),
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
  const HojaPapel({
    super.key,
    required this.papel,
    this.factor = 1,
    required this.child,
  });

  final TokensContextuales papel;
  final double factor;
  final Widget child;

  @override
  Widget build(BuildContext context) => EnPapel(
    papel: papel,
    factor: factor,
    child: Theme(
      data: AppTheme.deTema(papel),
      child: ColoredBox(color: papel.bg, child: child),
    ),
  );
}
