import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';

/// Perfil: el cuerpo de la pestaña (el shell pone el fondo y la barra).
class PerfilConocimientoScreen extends StatelessWidget {
  const PerfilConocimientoScreen({
    super.key,
    required this.activa,
    required this.usuarioId,
  });

  /// Si es la pestaña que se ve.
  final bool activa;
  final int usuarioId;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return EstadoVacio(titulo: t.navPerfil, texto: t.pestanaEnObras);
  }
}
