import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

abstract final class ConocimientoColors {
  static const papel = Color(0xFFF6F0E3);
  static const papelProfundo = Color(0xFFE8DCC5);
  static const azul = Color(0xFF174DA0);
  static const azulProfundo = Color(0xFF103C82);
  static const tinta = Color(0xFF182844);
  static const tintaSuave = Color(0xFF52627A);
  static const terracota = Color(0xFF9B6047);
  static const dorado = Color(0xFFB18A4A);
  static const linea = Color(0x33233F68);
}

ThemeData temaConocimiento(TokensContextuales equipado) {
  final base = AppTheme.deTema(equipado);
  final esquema =
      ColorScheme.fromSeed(
        seedColor: ConocimientoColors.azul,
        brightness: Brightness.light,
      ).copyWith(
        primary: ConocimientoColors.azul,
        onPrimary: Colors.white,
        secondary: ConocimientoColors.dorado,
        onSecondary: ConocimientoColors.tinta,
        surface: ConocimientoColors.papel,
        onSurface: ConocimientoColors.tinta,
        error: ConocimientoColors.terracota,
        onError: Colors.white,
      );
  final sans = GoogleFonts.ibmPlexSansTextTheme(base.textTheme);

  return base.copyWith(
    colorScheme: esquema,
    scaffoldBackgroundColor: ConocimientoColors.papel,
    canvasColor: ConocimientoColors.papel,
    dividerColor: ConocimientoColors.linea,
    textTheme: sans.copyWith(
      displayLarge: GoogleFonts.fraunces(
        textStyle: sans.displayLarge,
        color: ConocimientoColors.azulProfundo,
        fontWeight: FontWeight.w600,
      ),
      displayMedium: GoogleFonts.fraunces(
        textStyle: sans.displayMedium,
        color: ConocimientoColors.azulProfundo,
        fontWeight: FontWeight.w600,
      ),
      headlineLarge: GoogleFonts.fraunces(
        textStyle: sans.headlineLarge,
        color: ConocimientoColors.azulProfundo,
        fontWeight: FontWeight.w600,
      ),
      headlineMedium: GoogleFonts.fraunces(
        textStyle: sans.headlineMedium,
        color: ConocimientoColors.azulProfundo,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: GoogleFonts.fraunces(
        textStyle: sans.titleLarge,
        color: ConocimientoColors.azulProfundo,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: GoogleFonts.ibmPlexSans(
        textStyle: sans.titleMedium,
        color: ConocimientoColors.tinta,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: GoogleFonts.ibmPlexSans(
        textStyle: sans.bodyLarge,
        color: ConocimientoColors.tinta,
      ),
      bodyMedium: GoogleFonts.ibmPlexSans(
        textStyle: sans.bodyMedium,
        color: ConocimientoColors.tinta,
      ),
      labelLarge: GoogleFonts.ibmPlexSans(
        textStyle: sans.labelLarge,
        color: ConocimientoColors.tinta,
        fontWeight: FontWeight.w600,
      ),
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: ConocimientoColors.papel,
      foregroundColor: ConocimientoColors.azulProfundo,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.fraunces(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: ConocimientoColors.azulProfundo,
      ),
      iconTheme: const IconThemeData(color: ConocimientoColors.azul),
    ),
    iconTheme: const IconThemeData(color: ConocimientoColors.azul),
    dividerTheme: const DividerThemeData(
      color: ConocimientoColors.linea,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: ConocimientoColors.azul,
      linearTrackColor: ConocimientoColors.papelProfundo,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ConocimientoColors.azulProfundo,
      contentTextStyle: GoogleFonts.ibmPlexSans(color: Colors.white),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: ConocimientoColors.azul,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ConocimientoColors.azul,
        side: const BorderSide(color: ConocimientoColors.azul),
        shape: const RoundedRectangleBorder(),
      ),
    ),
  );
}

BoxDecoration marcoEditorial({
  Color color = ConocimientoColors.papel,
  Color borderColor = ConocimientoColors.linea,
  bool sombra = true,
}) {
  return BoxDecoration(
    color: color,
    border: Border.all(color: borderColor),
    boxShadow: sombra
        ? const [
            BoxShadow(
              color: Color(0x1C18304D),
              offset: Offset(4, 4),
              blurRadius: 0,
            ),
          ]
        : null,
  );
}
