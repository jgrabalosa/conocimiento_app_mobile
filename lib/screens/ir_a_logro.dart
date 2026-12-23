import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../services/servicios_conocimiento.dart';

/// Abre Logros en el de [codigo] (una medalla de la Biblioteca o del final de la
/// píldora, o el que se acaba de celebrar).
Future<void> irALogro(BuildContext context, String codigo) async {
  final navegador = Navigator.of(context);
  final usuarioId = await AmbitoConocimiento.de(context).usuarioActual();
  if (usuarioId == null || !navegador.mounted) return;
  await navegador.push(
    MaterialPageRoute<void>(
      builder: (_) => LogrosScreen(usuarioId: usuarioId, irA: codigo),
    ),
  );
}
