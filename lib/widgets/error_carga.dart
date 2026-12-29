import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

/// Estado de error de una carga inicial, con Nori y su botón de reintentar.
///
/// Lo usan el portal y el onboarding: los dos arrancan pidiendo algo al
/// backend y ninguno de los dos puede dejar al usuario girando una rueda
/// infinita si no hay red.
///
/// El texto sale de [MensajesError], no del cuerpo crudo del backend.
class ErrorCarga extends StatelessWidget {
  final Object error;
  final VoidCallback onReintentar;

  const ErrorCarga({
    super.key,
    required this.error,
    required this.onReintentar,
  });

  @override
  Widget build(BuildContext context) => EstadoError(
    texto: MensajesError.de(context, error),
    alReintentar: onReintentar,
  );
}
