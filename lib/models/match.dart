import 'json.dart';
import 'pildora.dart';
import 'temas.dart';

/// Por qué Match no tiene nada que enseñar. Cada uno, con su texto y su salida.
enum FinMatch {
  /// Quedan, pero salen al leer alguna de las que tiene por leer.
  cerradas,

  /// Se miraba un solo subtema y de ese no queda ninguna.
  subtema,

  /// Las tiene todas y falta leer.
  porLeer,
  todoLeido,

  /// No hay ninguna publicada.
  sinPildoras;

  /// `null` si no hay fin; uno que esta versión no conoce es [todoLeido].
  static FinMatch? de(Object? v) => switch (v) {
    null => null,
    'CERRADAS' => cerradas,
    'SUBTEMA' => subtema,
    'POR_LEER' => porLeer,
    'SIN_PILDORAS' => sinPildoras,
    _ => todoLeido,
  };
}

/// Una píldora que se propone en Match.
class TarjetaMatch {
  const TarjetaMatch({
    required this.pildora,
    this.libro,
    this.autor,
    this.portadaSvg,
    this.subtema,
  });

  final PildoraResumen pildora;

  /// Los de su primera fuente.
  final String? libro;
  final String? autor;
  final String? portadaSvg;
  final CuentaSubtema? subtema;

  int get id => pildora.id;

  static TarjetaMatch? deJson(Object? json) {
    final m = mapaDe(json);
    if (m == null || mapaDe(m['pildora']) == null) return null;
    try {
      return TarjetaMatch(
        pildora: PildoraResumen.fromJson(m['pildora']),
        libro: textoSinBlancos(m['libro']),
        autor: textoSinBlancos(m['autor']),
        portadaSvg: textoSinBlancos(m['portadaSvg']),
        subtema: CuentaSubtema.deJson(m['subtema']),
      );
    } on FormatException {
      return null;
    }
  }
}

/// Lo que da Match de una vez.
class LoteMatch {
  const LoteMatch({
    this.tarjetas = const [],
    this.fin,
    this.porLeer = 0,
    this.hayMas = false,
  });

  final List<TarjetaMatch> tarjetas;

  /// Solo sin [tarjetas]. Sin ellas y con `null`, las que quedan son justo las
  /// que se pidió excluir.
  final FinMatch? fin;

  /// Cuántas tiene por leer, de todos los subtemas.
  final int porLeer;

  /// Le quedan por conseguir en subtemas que no está mirando.
  final bool hayMas;

  factory LoteMatch.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const LoteMatch(fin: FinMatch.todoLeido);
    return LoteMatch(
      tarjetas: listaDe(
        m['pildoras'],
      ).map(TarjetaMatch.deJson).nonNulls.toList(),
      fin: FinMatch.de(m['fin']),
      porLeer: enteroDe(m['porLeer']) ?? 0,
      hayMas: boolDe(m['hayMas']) ?? false,
    );
  }
}
