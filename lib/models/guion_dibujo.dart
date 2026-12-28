import 'dart:convert';
import 'dart:ui';

import 'json.dart';

/// Un trozo de una animación, en fotogramas: del primero al último que se ve.
class Tramo {
  const Tramo(this.desde, this.hasta);

  final double desde;
  final double hasta;
}

/// Un sitio del dibujo que se toca: enseña su [tramo].
class ZonaJuego {
  const ZonaJuego({required this.caja, required this.tramo, this.nombre});

  /// En las medidas de la animación.
  final Rect caja;
  final Tramo tramo;

  /// Lo que dice TalkBack; sin él, la zona no se anuncia.
  final String? nombre;
}

/// Un tramo que lleva el dedo: de [x0] a [x1] elige el fotograma.
class DedoJuego {
  const DedoJuego({
    required this.tramo,
    required this.x0,
    required this.x1,
    required this.y0,
    required this.y,
    required this.en,
    required this.va,
  });

  final Tramo tramo;
  final double x0;
  final double x1;

  /// Desde qué altura se coge: por encima, un toque es un toque.
  final double y0;

  /// Dónde se enseña el gesto: a esa altura, de [en] a [va] (de 0 a 1) y vuelta.
  final double y;
  final double en;
  final double va;
}

/// Lo que se puede tocar en un paso del dibujo: [zonas] o [dedo].
class JuegoDibujo {
  const JuegoDibujo({
    required this.paso,
    required this.dice,
    required this.luego,
    this.zonas = const [],
    this.dedo,
  });

  /// En qué paso, desde 0.
  final int paso;

  /// Qué hay que hacer, y qué se dice cuando ya se ha hecho.
  final String dice;
  final String luego;
  final List<ZonaJuego> zonas;
  final DedoJuego? dedo;
}

/// Una animación que no trae el dibujo, sino cuál es: uno hecho con código que lleva
/// la app. En la raíz, `"dibujo": {"nombre": "moneda", "tarjeta": 1}`.
class DibujoPedido {
  const DibujoPedido(this.nombre, this.tarjeta);

  final String nombre;

  /// Cuál de las suyas, desde 0.
  final int tarjeta;

  static DibujoPedido? leer(String json) {
    if (!json.contains('"dibujo"')) return null;
    try {
      final m = mapaDe(mapaDe(jsonDecode(json))?['dibujo']);
      final nombre = textoSinBlancos(m?['nombre']);
      final tarjeta = enteroDe(m?['tarjeta']);
      if (nombre == null || tarjeta == null || tarjeta < 1) return null;
      return DibujoPedido(nombre, tarjeta - 1);
    } on FormatException {
      return null;
    }
  }
}

/// Cómo se cuenta una animación toque a toque. Sale del propio Lottie: sus
/// marcas (`paso-1`, `paso-2`…) dicen los pasos; las demás, los tramos de los
/// juegos; `bucle-<nombre>`, lo que se repite al acabar un paso o un tramo; y el
/// campo `juego`, qué se toca.
class GuionDibujo {
  const GuionDibujo({required this.pasos, this.bucles = const {}, this.juego});

  final List<Tramo> pasos;

  /// Lo que se repite detrás de cada tramo.
  final Map<Tramo, Tramo> bucles;
  final JuegoDibujo? juego;

  /// `null` si la animación no va por pasos (menos de dos) o no se entiende.
  /// Un juego mal escrito se queda fuera: el dibujo se cuenta igual.
  static GuionDibujo? leer(String json) {
    try {
      final m = mapaDe(jsonDecode(json));
      if (m == null) return null;
      final marcas = <String, Tramo>{};
      for (final v in listaDe(m['markers'])) {
        final marca = mapaDe(v);
        final desde = _numero(marca?['tm']);
        final dura = _numero(marca?['dr']);
        if (desde == null || dura == null || dura < 1) continue;
        marcas['${marca!['cm']}'] = Tramo(desde, desde + dura - 1);
      }
      final pasos = <Tramo>[];
      for (Tramo? p; (p = marcas['paso-${pasos.length + 1}']) != null;) {
        pasos.add(p!);
      }
      if (pasos.length < 2) return null;
      return GuionDibujo(
        pasos: pasos,
        bucles: {
          for (final MapEntry(:key, :value) in marcas.entries)
            value: ?marcas['bucle-$key'],
        },
        juego: _juego(mapaDe(m['juego']), marcas, pasos.length),
      );
    } on FormatException {
      return null;
    }
  }

  static JuegoDibujo? _juego(
    Map<String, Object?>? m,
    Map<String, Tramo> marcas,
    int pasos,
  ) {
    if (m == null) return null;
    final paso = enteroDe(m['paso']);
    final dice = textoSinBlancos(m['dice']);
    final luego = textoSinBlancos(m['luego']);
    if (paso == null || paso < 1 || paso > pasos) return null;
    if (dice == null || luego == null) return null;
    final zonas = <ZonaJuego>[];
    for (final v in listaDe(m['zonas'])) {
      final z = mapaDe(v);
      final caja = _caja(z);
      final tramo = marcas[z?['tramo']];
      if (caja == null || tramo == null) return null;
      zonas.add(
        ZonaJuego(
          caja: caja,
          tramo: tramo,
          nombre: textoSinBlancos(z!['nombre']),
        ),
      );
    }
    final dedo = _dedo(mapaDe(m['dedo']), marcas);
    if (zonas.isEmpty == (dedo == null)) return null;
    return JuegoDibujo(
      paso: paso - 1,
      dice: dice,
      luego: luego,
      zonas: zonas,
      dedo: dedo,
    );
  }

  static Rect? _caja(Map<String, Object?>? z) {
    final x0 = _numero(z?['x0']), y0 = _numero(z?['y0']);
    final x1 = _numero(z?['x1']), y1 = _numero(z?['y1']);
    if (x0 == null || y0 == null || x1 == null || y1 == null) return null;
    return Rect.fromLTRB(x0, y0, x1, y1);
  }

  static DedoJuego? _dedo(Map<String, Object?>? d, Map<String, Tramo> marcas) {
    final tramo = marcas[d?['tramo']];
    final x0 = _numero(d?['x0']), x1 = _numero(d?['x1']);
    final y0 = _numero(d?['y0']), y = _numero(d?['y']);
    if (tramo == null || x0 == null || x1 == null || x1 <= x0) return null;
    if (y0 == null || y == null) return null;
    return DedoJuego(
      tramo: tramo,
      x0: x0,
      x1: x1,
      y0: y0,
      y: y,
      en: (_numero(d?['en']) ?? 0).clamp(0, 1),
      va: (_numero(d?['va']) ?? 0.6).clamp(0, 1),
    );
  }

  static double? _numero(Object? v) => v is num ? v.toDouble() : null;
}
