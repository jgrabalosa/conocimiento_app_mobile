import 'package:flutter/material.dart';
import 'package:norday_flutter_core/services/escribir_a_norday.dart';

import '../l10n/app_localizations.dart';

/// Abre el correo para escribirnos. Sin una app de correo, lo dice.
Future<void> escribirnos(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  final mensajero = ScaffoldMessenger.of(context);
  final hecho = await escribirANorday(
    direccion: 'hola@norday.app',
    asunto: l.appNombre,
  );
  if (!hecho) {
    mensajero.showSnackBar(SnackBar(content: Text(l.correoNoHayApp)));
  }
}
