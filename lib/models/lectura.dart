import 'json.dart';
import 'pildora.dart';
import 'premio.dart';
import 'racha.dart';
import 'reto.dart';
import 'temas.dart';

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
    this.subtema,
    this.medallas = const [],
    this.logrosMedallas = const [],
    this.hanSalido = false,
    this.racha,
  });

  /// Cómo va ahora el subtema de la píldora; `null` si no se sabe.
  final CuentaSubtema? subtema;

  /// Los cuartos de su subtema ganados con esta lectura, de 1 a 4.
  final List<int> medallas;

  /// El código de logro de cada una de [medallas], en el mismo orden.
  final List<String> logrosMedallas;

  /// Con ella salen píldoras nuevas de su subtema.
  final bool hanSalido;
  final Racha? racha;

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
      subtema: CuentaSubtema.deJson(m['subtema']),
      medallas: [
        for (final n in listaDe(m['medallas']).map(enteroDe).nonNulls)
          if (n >= 1 && n <= 4) n,
      ],
      logrosMedallas: listaDe(
        m['logrosMedallas'],
      ).map(textoDe).nonNulls.toList(),
      hanSalido: boolDe(m['hanSalido']) ?? false,
      racha: mapaDe(m['racha']) == null ? null : Racha.fromJson(m['racha']),
    );
  }
}
