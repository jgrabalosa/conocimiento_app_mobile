import 'dart:async';

/// Los logros que da el servidor mientras se lee o se contesta, guardados para
/// celebrarlos juntos al llegar al final. Uno por pantalla. Sin Flutter.
class LogrosPorCelebrar {
  LogrosPorCelebrar(this._celebrar);

  final Future<void> Function(List<String> codigos) _celebrar;

  final List<String> _pendientes = [];

  /// Todo lo anotado en esta pantalla, aunque ya se celebrara.
  final Set<String> _vistos = {};
  bool _cerrado = false;

  /// Guarda [codigos] en orden, sin repetir los ya anotados. Cerrada ya la
  /// pantalla, los nuevos se celebran al momento.
  void anotar(List<String> codigos) {
    for (final c in codigos) {
      if (_vistos.add(c)) _pendientes.add(c);
    }
    if (_cerrado) _enviar();
  }

  /// Manda los pendientes en una sola llamada. Sin pendientes, no llama.
  void celebrar() => _enviar();

  /// La pantalla se cierra: lo pendiente se celebra en una microtarea, nunca
  /// dentro de esta llamada (viene de `dispose`).
  void cerrar() {
    _cerrado = true;
    if (_pendientes.isEmpty) return;
    scheduleMicrotask(_enviar);
  }

  void _enviar() {
    if (_pendientes.isEmpty) return;
    final lista = List<String>.of(_pendientes);
    _pendientes.clear();
    unawaited(_celebrar(lista));
  }
}
