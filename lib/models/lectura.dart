import 'json.dart';
import 'pildora.dart';
import 'premio.dart';
import 'reto.dart';

/// Una lectura pendiente de enviar. La [clave] la hace idempotente: reenviarla
/// con el mismo cuerpo no cuenta dos veces.
class PeticionLectura {
  const PeticionLectura({
    required this.clave,
    required this.pildoraId,
    required this.leidaUtc,
  });

  final String clave;
  final int pildoraId;
  final DateTime leidaUtc;

  Map<String, Object?> toJson() => {
    'clave': clave,
    'pildoraId': pildoraId,
    'leidaUtc': leidaUtc.toUtc().toIso8601String(),
  };

  /// `null` si falta algo.
  static PeticionLectura? desdeJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return null;
    final clave = textoDe(m['clave']);
    final id = enteroDe(m['pildoraId']);
    final texto = textoDe(m['leidaUtc']);
    final fecha = texto == null ? null : DateTime.tryParse(texto);
    if (clave == null || id == null || fecha == null) return null;
    return PeticionLectura(
      clave: clave,
      pildoraId: id,
      leidaUtc: fecha.toUtc(),
    );
  }
}

class ResultadoLectura {
  const ResultadoLectura({
    this.premio = const Premio(),
    this.retoInmediato,
    this.retosProgramados = 0,
    this.estado = EstadoPildora.nueva,
    this.diasRetos = const [],
  });

  /// Dentro de cuántos días vuelve cada reto (lo dice el servidor).
  final List<int> diasRetos;
  final Premio premio;
  final Reto? retoInmediato;
  final int retosProgramados;
  final EstadoPildora estado;

  factory ResultadoLectura.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const ResultadoLectura();
    Reto? reto;
    if (mapaDe(m['retoInmediato']) != null) {
      try {
        reto = Reto.fromJson(m['retoInmediato']);
      } on FormatException {
        reto = null;
      }
    }
    return ResultadoLectura(
      premio: Premio.fromJson(m['premio']),
      retoInmediato: reto,
      retosProgramados: enteroDe(m['retosProgramados']) ?? 0,
      estado: EstadoPildora.de(m['estado']),
      diasRetos: listaDe(m['diasRetos']).map(enteroDe).nonNulls.toList(),
    );
  }
}
