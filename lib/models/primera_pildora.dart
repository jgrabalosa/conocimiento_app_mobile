import 'json.dart';
import 'pildora.dart';

/// Una de las portadas que se ofrecen la primera vez: la píldora y su dibujo.
class PrimeraPildora {
  const PrimeraPildora({required this.pildora, this.portadaSvg});

  final PildoraResumen pildora;

  /// El dibujo de la portada, si la píldora lo tiene.
  final String? portadaSvg;

  /// `null` si la fila no se entiende.
  static PrimeraPildora? deJson(Object? json) {
    final m = mapaDe(json);
    if (m == null || mapaDe(m['pildora']) == null) return null;
    try {
      final svg = textoDe(m['portadaSvg']);
      return PrimeraPildora(
        pildora: PildoraResumen.fromJson(m['pildora']),
        portadaSvg: (svg == null || svg.trim().isEmpty) ? null : svg,
      );
    } on FormatException {
      return null;
    }
  }

  /// Las filas de `{"pildoras": [...]}`; la que no se entiende se salta.
  static List<PrimeraPildora> lista(Object? json) {
    final m = mapaDe(json);
    final salida = <PrimeraPildora>[];
    if (m == null) return salida;
    for (final e in listaDe(m['pildoras'])) {
      final p = deJson(e);
      if (p != null) salida.add(p);
    }
    return salida;
  }
}
