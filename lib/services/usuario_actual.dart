import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'estado_nori.dart';

int? _ultimoUsuario;

/// Las caras que el core sabe pintar. Cualquier otra cosa, `null`: el core
/// pinta un valor que no conoce como `triste`, y aquí se prefiere `feliz`.
String? caraDeNori(Object? v) =>
    v is String && const {'triste', 'dormida', 'feliz', 'exultante'}.contains(v)
    ? v
    : null;

/// El `usuarioId` de la sesión guardada, o `null` si no hay o no es válido.
Future<int?> usuarioIdActual() async {
  final usuario = await ApiServiceCore.getUsuarioLocal();
  final id = usuario?['usuarioId'];
  return id is int && id > 0 ? id : null;
}

/// Lee a Nori del backend y publica su fase. Un fallo no sale: Nori se pinta
/// con la fase de siempre.
Future<void> cargarMascotaDelBackend(int usuarioId) async {
  // Si el usuario cambia, la cara del anterior no se queda.
  if (_ultimoUsuario != usuarioId) estadoNoriNotifier.value = null;
  _ultimoUsuario = usuarioId;
  try {
    final datos = await ApiServiceCore.getMascota(usuarioId);
    final fase = datos['fase'];
    faseMascotaNotifier.value = fase is String ? fase : null;
    estadoNoriNotifier.value = caraDeNori(animoDeMascota(datos));
  } catch (_) {
    // Nori se queda como estaba.
  }
}
