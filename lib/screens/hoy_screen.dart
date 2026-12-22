import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';

/// Hoy: el cuerpo de la pestaña (el shell pone el fondo y la barra).
class HoyScreen extends StatelessWidget {
  const HoyScreen({super.key, required this.activa});

  /// Si es la pestaña que se ve.
  final bool activa;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return EstadoVacio(titulo: t.navHoy, texto: t.pestanaEnObras);
  }
}
