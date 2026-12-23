/// Lectura de JSON sin sorpresas: lo que no es del tipo esperado es `null` (o
/// la lista vacía). Un campo nuevo o raro del backend no tumba una pantalla.
Map<String, Object?>? mapaDe(Object? v) =>
    v is Map ? v.map((k, x) => MapEntry('$k', x)) : null;

List<Object?> listaDe(Object? v) => v is List ? v : const [];

int? enteroDe(Object? v) => v is num ? v.toInt() : null;

String? textoDe(Object? v) => v is String ? v : null;

/// `null` si no es un texto o está en blanco.
String? textoSinBlancos(Object? v) {
  final t = textoDe(v);
  return t == null || t.trim().isEmpty ? null : t;
}

bool? boolDe(Object? v) => v is bool ? v : null;
