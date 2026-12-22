import 'package:norday_flutter_core/norday_flutter_core.dart';

bool _enCurso = false;

/// Pide otra vez la identidad, la ropa y el cuarto al volver a la app: pueden
/// haber cambiado desde otra app de Norday, que comparte la cuenta. Copiado de
/// Norday Focus. Si falla, el core deja lo último que confirmó el servidor. No
/// se solapan dos peticiones y nunca lanza.
Future<void> recargarIdentidadAlVolver(
  int usuarioId, {
  Future<bool?> Function(int)? cargar,
}) async {
  if (usuarioId <= 0 || _enCurso) return;
  _enCurso = true;
  try {
    await (cargar ?? Equipamiento.cargarDeUsuarioSiSePuede)(usuarioId);
  } catch (_) {
    // El aspecto nunca debe romper la app.
  } finally {
    _enCurso = false;
  }
}
