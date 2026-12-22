import 'json.dart';
import 'pildora.dart';

enum MotivoHoy {
  faltaReto,
  ruta,
  cola,
  nueva;

  /// `null` si no hay motivo o no se conoce.
  static MotivoHoy? de(Object? v) => switch (v) {
    'FALTA_RETO' => faltaReto,
    'RUTA' => ruta,
    'COLA' => cola,
    'NUEVA' => nueva,
    _ => null,
  };
}

class BandejaResumen {
  const BandejaResumen({this.pendientes = 0, this.limite = 5, this.faltan = 0});

  final int pendientes;
  final int limite;
  final int faltan;

  factory BandejaResumen.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const BandejaResumen();
    return BandejaResumen(
      pendientes: enteroDe(m['pendientes']) ?? 0,
      limite: enteroDe(m['limite']) ?? 5,
      faltan: enteroDe(m['faltan']) ?? 0,
    );
  }
}

class Racha {
  const Racha({
    this.dias = 0,
    this.hoyCuenta = false,
    this.protectores = 0,
    this.protegidaAyer = false,
  });

  final int dias;
  final bool hoyCuenta;

  /// Los que tiene guardados; los cuenta el servidor.
  final int protectores;

  /// Ayer no pasó y un protector salvó la racha.
  final bool protegidaAyer;

  factory Racha.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const Racha();
    return Racha(
      dias: enteroDe(m['dias']) ?? 0,
      hoyCuenta: boolDe(m['hoyCuenta']) ?? false,
      protectores: enteroDe(m['protectores']) ?? 0,
      protegidaAyer: boolDe(m['protegidaAyer']) ?? false,
    );
  }
}

class RutaEnCurso {
  const RutaEnCurso({
    required this.id,
    this.titulo = '',
    this.hechas = 0,
    this.total = 0,
  });

  final int id;
  final String titulo;
  final int hechas;
  final int total;

  factory RutaEnCurso.fromJson(Object? json) {
    final m = mapaDe(json);
    final id = m == null ? null : enteroDe(m['id']);
    if (m == null || id == null) {
      throw const FormatException('RutaEnCurso sin id');
    }
    return RutaEnCurso(
      id: id,
      titulo: textoDe(m['titulo']) ?? '',
      hechas: enteroDe(m['hechas']) ?? 0,
      total: enteroDe(m['total']) ?? 0,
    );
  }
}

class Hoy {
  const Hoy({
    this.siguiente,
    this.portadaSvg,
    this.motivo,
    this.bandeja = const BandejaResumen(),
    this.racha = const Racha(),
    this.rutaEnCurso,
    this.hechasHoy = 0,
  });

  final PildoraResumen? siguiente;

  /// El dibujo de la portada de [siguiente], si lo tiene.
  final String? portadaSvg;
  final MotivoHoy? motivo;
  final BandejaResumen bandeja;
  final Racha racha;
  final RutaEnCurso? rutaEnCurso;
  final int hechasHoy;

  factory Hoy.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const Hoy();
    PildoraResumen? siguiente;
    try {
      siguiente = mapaDe(m['siguiente']) == null
          ? null
          : PildoraResumen.fromJson(m['siguiente']);
    } on FormatException {
      siguiente = null;
    }
    RutaEnCurso? ruta;
    try {
      ruta = mapaDe(m['rutaEnCurso']) == null
          ? null
          : RutaEnCurso.fromJson(m['rutaEnCurso']);
    } on FormatException {
      ruta = null;
    }
    return Hoy(
      siguiente: siguiente,
      portadaSvg: (textoDe(m['portadaSvg'])?.trim().isEmpty ?? true)
          ? null
          : textoDe(m['portadaSvg']),
      motivo: MotivoHoy.de(m['motivo']),
      bandeja: BandejaResumen.fromJson(m['bandeja']),
      racha: Racha.fromJson(m['racha']),
      rutaEnCurso: ruta,
      hechasHoy: enteroDe(m['hechasHoy']) ?? 0,
    );
  }
}
