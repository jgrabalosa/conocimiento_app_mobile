import 'package:norday_flutter_core/norday_flutter_core.dart';

/// El `usuarioId` de la sesión guardada, o `null` si no hay o no es válido.
Future<int?> usuarioIdActual() async {
  final usuario = await ApiServiceCore.getUsuarioLocal();
  final id = usuario?['usuarioId'];
  return id is int && id > 0 ? id : null;
}

/// Lee a Nori del backend y publica su fase. Un fallo no sale: Nori se pinta
/// con la fase de siempre.
Future<void> cargarMascotaDelBackend(int usuarioId) async {
  try {
    final datos = await ApiServiceCore.getMascota(usuarioId);
    final fase = datos['fase'];
    faseMascotaNotifier.value = fase is String ? fase : null;
  } catch (_) {
    // Nori se queda como estaba.
  }
}
