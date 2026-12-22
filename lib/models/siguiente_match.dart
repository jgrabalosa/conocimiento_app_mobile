import 'json.dart';
import 'pildora.dart';

/// La píldora que el servidor propone en Match, o que no hay más contenido.
class SiguienteMatch {
  const SiguienteMatch({
    this.pildora,
    this.hayContenido = false,
    this.portadaSvg,
  });

  final PildoraResumen? pildora;
  final bool hayContenido;

  /// El dibujo de la portada, si la píldora lo tiene.
  final String? portadaSvg;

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
      portadaSvg: (textoDe(m['portadaSvg'])?.trim().isEmpty ?? true)
          ? null
          : textoDe(m['portadaSvg']),
    );
  }
}
