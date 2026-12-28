import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:norday_flutter_core/widgets/preview_identidad_tienda.dart';

import '../l10n/app_localizations.dart';
import 'carta_match.dart';

/// Lo que enseña la muestra de una identidad en Conocimiento
/// (`TextosApp.muestraIdentidad`): Match en pequeño, con una carta y sus
/// botones. Sin registrarla, el core enseña los hábitos de Habits.
///
/// Todo sale de [identidad], la que se mira; nunca de la equipada. Es un
/// dibujo: no se toca.
class MuestraConocimiento extends StatelessWidget {
  const MuestraConocimiento({super.key, required this.identidad});

  final IdentidadPaleta identidad;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final id = identidad;
    final p = id.tokens;
    TextStyle letra(String familia, double tamano, Color color) =>
        GoogleFonts.getFont(
          familia,
          fontSize: tamano,
          fontWeight: FontWeight.w600,
          color: color,
        );
    Widget boton(IconData icono, {required bool si}) {
      final color = tintaMatch(si: si, fondo: p.surface);
      return Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: p.surface,
          border: Border.all(color: color, width: 2),
        ),
        child: Icon(icono, size: 24, color: color),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: MaquetaPreviewIdentidad.decoracionTarjeta(id),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.primary.withValues(alpha: 0.18),
                ),
                child: Icon(LucideIcons.bookOpen, size: 26, color: p.primary),
              ),
              const SizedBox(height: 10),
              Text(
                l.muestraGancho,
                textAlign: TextAlign.center,
                style: letra(id.fontDisplay, 17, p.text),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            boton(Icons.close_rounded, si: false),
            const SizedBox(width: 20),
            boton(Icons.favorite_rounded, si: true),
          ],
        ),
      ],
    );
  }
}
