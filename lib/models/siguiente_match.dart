import 'json.dart';
import 'pildora.dart';

/// La píldora que el servidor propone en Match, o que no hay más contenido.
class SiguienteMatch {
  const SiguienteMatch({this.pildora, this.hayContenido = false});

  final PildoraResumen? pildora;
  final bool hayContenido;

  factory SiguienteMatch.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const SiguienteMatch();
    PildoraResumen? pildora;
    try {
      pildora = mapaDe(m['pildora']) == null
          ? null
          : PildoraResumen.fromJson(m['pildora']);
    } on FormatException {
      pildora = null;
    }
    return SiguienteMatch(
      pildora: pildora,
      hayContenido: boolDe(m['hayContenido']) ?? false,
    );
  }
}
