import 'json.dart';
import 'pildora.dart';

class RutaResumen {
  const RutaResumen({
    required this.id,
    this.codigo,
    this.titulo = '',
    this.descripcion,
    this.ramaId,
    this.hechas = 0,
    this.total = 0,
    this.portadaSvg,
  });

  final int id;
  final String? codigo;
  final String titulo;
  final String? descripcion;
  final int? ramaId;
  final int hechas;
  final int total;

  /// El dibujo de su primera píldora que lo tenga.
  final String? portadaSvg;

  factory RutaResumen.fromJson(Object? json) {
    final m = mapaDe(json);
    final id = m == null ? null : enteroDe(m['id']);
    if (m == null || id == null) {
      throw const FormatException('RutaResumen sin id');
    }
    return RutaResumen(
      id: id,
      codigo: textoDe(m['codigo']),
      titulo: textoDe(m['titulo']) ?? '',
      descripcion: textoDe(m['descripcion']),
      ramaId: enteroDe(m['ramaId']),
      hechas: enteroDe(m['hechas']) ?? 0,
      total: enteroDe(m['total']) ?? 0,
      portadaSvg: textoDe(m['portadaSvg']),
    );
  }

  /// Las rutas de una lista; la que no tiene `id` se salta.
  static List<RutaResumen> lista(Object? json) {
    final salida = <RutaResumen>[];
    for (final e in listaDe(json)) {
      try {
        salida.add(RutaResumen.fromJson(e));
      } on FormatException {
        continue;
      }
    }
    return salida;
  }
}

class NivelRuta {
  const NivelRuta({
    required this.nivel,
    this.abierto = false,
    this.faltan = 0,
    this.hechas = 0,
    this.total = 0,
    this.pildoras = const [],
  });

  final int nivel;
  final bool abierto;
  final int faltan;
  final int hechas;
  final int total;
  final List<PildoraResumen> pildoras;

  factory NivelRuta.fromJson(Object? json) {
    final m = mapaDe(json);
    final nivel = m == null ? null : enteroDe(m['nivel']);
    if (m == null || nivel == null) {
      throw const FormatException('NivelRuta sin nivel');
    }
    return NivelRuta(
      nivel: nivel,
      abierto: boolDe(m['abierto']) ?? false,
      faltan: enteroDe(m['faltan']) ?? 0,
      hechas: enteroDe(m['hechas']) ?? 0,
      total: enteroDe(m['total']) ?? 0,
      pildoras: resumenesDe(m['pildoras']),
    );
  }
}

class RutaDetalle {
  const RutaDetalle({required this.ruta, this.niveles = const []});

  final RutaResumen ruta;
  final List<NivelRuta> niveles;

  factory RutaDetalle.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) throw const FormatException('RutaDetalle no es un objeto');
    final niveles = <NivelRuta>[];
    for (final n in listaDe(m['niveles'])) {
      try {
        niveles.add(NivelRuta.fromJson(n));
      } on FormatException {
        continue;
      }
    }
    return RutaDetalle(ruta: RutaResumen.fromJson(m), niveles: niveles);
  }
}
