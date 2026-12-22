import 'json.dart';
import 'premio.dart';

/// Un reto pendiente de responder. Si viene de la bandeja trae la píldora de
/// la que sale y el día en que se leyó.
class Reto {
  const Reto({
    required this.id,
    this.enunciado = '',
    this.opciones = const [],
    this.pildoraId,
    this.pildoraTitulo,
    this.leidaEl,
  });

  final int id;
  final String enunciado;
  final List<String> opciones;
  final int? pildoraId;
  final String? pildoraTitulo;

  /// Un día, sin hora.
  final DateTime? leidaEl;

  factory Reto.fromJson(Object? json) {
    final m = mapaDe(json);
    final id = m == null ? null : enteroDe(m['id']);
    if (m == null || id == null) throw const FormatException('Reto sin id');
    final pildora = mapaDe(m['pildora']);
    return Reto(
      id: id,
      enunciado: textoDe(m['enunciado']) ?? '',
      opciones: listaDe(m['opciones']).whereType<String>().toList(),
      pildoraId: pildora == null ? null : enteroDe(pildora['id']),
      pildoraTitulo: pildora == null ? null : textoDe(pildora['titulo']),
      leidaEl: _dia(textoDe(m['leidaEl'])),
    );
  }
}

DateTime? _dia(String? texto) {
  if (texto == null) return null;
  final f = DateTime.tryParse(texto);
  return f == null ? null : DateTime(f.year, f.month, f.day);
}

class Bandeja {
  const Bandeja({
    this.limite = 5,
    this.pendientes = 0,
    this.atrasados = 0,
    this.faltan = 0,
    this.retos = const [],
  });

  final int limite;
  final int pendientes;
  final int atrasados;

  /// Cuántos faltan por contestar para quitar el freno: lo dice el servidor.
  final int faltan;
  final List<Reto> retos;

  factory Bandeja.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const Bandeja();
    final retos = <Reto>[];
    for (final r in listaDe(m['retos'])) {
      try {
        retos.add(Reto.fromJson(r));
      } on FormatException {
        continue;
      }
    }
    return Bandeja(
      limite: enteroDe(m['limite']) ?? 5,
      pendientes: enteroDe(m['pendientes']) ?? 0,
      atrasados: enteroDe(m['atrasados']) ?? 0,
      faltan: enteroDe(m['faltan']) ?? 0,
      retos: retos,
    );
  }
}

class RespuestaReto {
  const RespuestaReto({
    this.acierto = false,
    this.correcta = 0,
    this.explicacion,
    this.premio = const Premio(),
    this.vuelveEnDias,
    this.pendientes = 0,
    this.faltan = 0,
    this.pildoraHecha = false,
  });

  final bool acierto;
  final int correcta;
  final String? explicacion;
  final Premio premio;
  final int? vuelveEnDias;
  final int pendientes;
  final int faltan;
  final bool pildoraHecha;

  factory RespuestaReto.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const RespuestaReto();
    return RespuestaReto(
      acierto: boolDe(m['acierto']) ?? false,
      correcta: enteroDe(m['correcta']) ?? 0,
      explicacion: textoDe(m['explicacion']),
      premio: Premio.fromJson(m['premio']),
      vuelveEnDias: enteroDe(m['vuelveEnDias']),
      pendientes: enteroDe(m['pendientes']) ?? 0,
      faltan: enteroDe(m['faltan']) ?? 0,
      pildoraHecha: boolDe(m['pildoraHecha']) ?? false,
    );
  }
}
