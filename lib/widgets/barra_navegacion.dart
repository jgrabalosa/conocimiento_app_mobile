import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

/// El tema de la barra inferior según la identidad equipada: la forma del
/// indicador y el color de lo activo. Copiado de Norday Focus: las apps se
/// ven iguales en la barra.
NavigationBarThemeData barraNavegacionIdentidad(
  IdentidadPaleta id,
  TokensContextuales t,
  TextStyle? estiloEtiqueta, {
  FontWeight? pesoElegida,
}) {
  final ({ShapeBorder forma, Color color}) indicador = switch (id.forma) {
    FormaIdentidad.glass => (
      forma: formaIdentidad(id, radio: id.radioSecundario),
      color: t.primary.withValues(alpha: AppOpacidad.seleccion),
    ),
    FormaIdentidad.chamfer => (
      forma: BordeChaflan(
        chaflan: id.chaflan,
        side: BorderSide(color: t.primary, width: 1.2),
      ),
      color: t.primary.withValues(alpha: AppOpacidad.seleccion),
    ),
    FormaIdentidad.pill => (
      forma: BordeLapiz(
        radio: AppRadius.capsula,
        side: BorderSide(color: t.primaryTrazo, width: 1.3),
        rayas: t.primary,
      ),
      color: Colors.transparent,
    ),
  };
  return NavigationBarThemeData(
    backgroundColor: t.surface,
    indicatorColor: indicador.color,
    indicatorShape: indicador.forma,
    iconTheme: WidgetStateProperty.resolveWith(
      (estados) => IconThemeData(
        size: 24,
        color: estados.contains(WidgetState.selected)
            ? t.primaryTrazo
            : t.textMuted,
      ),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (estados) => (estiloEtiqueta ?? const TextStyle()).copyWith(
        fontWeight: estados.contains(WidgetState.selected)
            ? pesoElegida
            : estiloEtiqueta?.fontWeight,
        color: estados.contains(WidgetState.selected)
            ? t.successText
            : t.textMuted,
      ),
    ),
  );
}
