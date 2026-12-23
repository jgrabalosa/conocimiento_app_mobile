import 'json.dart';
import 'reto.dart';

enum EstadoPildora {
  nueva,
  enCola,
  faltaReto,
  hecha,
  bloqueada;

  /// Lo desconocido es [nueva].
  static EstadoPildora de(Object? v) => switch (v) {
    'NUEVA' => nueva,
    'EN_COLA' => enCola,
    'FALTA_RETO' => faltaReto,
    'HECHA' => hecha,
    'BLOQUEADA' => bloqueada,
    _ => nueva,
  };
}

enum TipoTarjeta {
  noriApertura,
  contenido,

  /// `FINAL` en el backend (palabra reservada en Dart).
  ultima,
  noriCierre,

  /// «¿Tú qué crees?», antes de leer. No es un reto.
  pregunta,

  /// Una que esta versión no conoce: la pantalla se la salta.
  desconocida;

  /// Lo que no se conoce es [desconocida].
  static TipoTarjeta de(Object? v) => switch (v) {
    'NORI_APERTURA' => noriApertura,
    'CONTENIDO' => contenido,
    'FINAL' => ultima,
    'NORI_CIERRE' => noriCierre,
    'PREGUNTA' => pregunta,
    _ => desconocida,
  };
}

int _idDe(Map<String, Object?> m, String que) {
  final id = enteroDe(m['id']);
  if (id == null) throw FormatException('$que sin id');
  return id;
}

Map<String, Object?> _mapaOError(Object? json, String que) {
  final m = mapaDe(json);
  if (m == null) throw FormatException('$que no es un objeto');
  return m;
}

class RamaRef {
  const RamaRef({
    required this.id,
    this.codigo = '',
    this.nombre = '',
    this.icono,
    this.color,
  });

  final int id;
  final String codigo;
  final String nombre;
  final String? icono;
  final String? color;

  factory RamaRef.fromJson(Object? json) {
    final m = _mapaOError(json, 'RamaRef');
    return RamaRef(
      id: _idDe(m, 'RamaRef'),
      codigo: textoDe(m['codigo']) ?? '',
      nombre: textoDe(m['nombre']) ?? '',
      icono: textoDe(m['icono']),
      color: textoDe(m['color']),
    );
  }
}

class RutaRef {
  const RutaRef({required this.id, this.titulo = ''});

  final int id;
  final String titulo;

  factory RutaRef.fromJson(Object? json) {
    final m = _mapaOError(json, 'RutaRef');
    return RutaRef(id: _idDe(m, 'RutaRef'), titulo: textoDe(m['titulo']) ?? '');
  }
}

class PildoraResumen {
  const PildoraResumen({
    required this.id,
    this.titulo = '',
    this.gancho = '',
    this.nivel = 1,
    this.minutos = 2,
    this.imagenUrl,
    this.rama,
    this.ruta,
    this.estado = EstadoPildora.nueva,
    this.guardada = false,
    this.version = 1,
  });

  final int id;
  final String titulo;
  final String gancho;
  final int nivel;
  final int minutos;
  final String? imagenUrl;
  final RamaRef? rama;
  final RutaRef? ruta;
  final EstadoPildora estado;
  final bool guardada;

  /// Sube cuando cambia el texto en el servidor.
  final int version;

  factory PildoraResumen.fromJson(Object? json) =>
      PildoraResumen._deMapa(_mapaOError(json, 'PildoraResumen'));

  factory PildoraResumen._deMapa(Map<String, Object?> m) {
    final id = _idDe(m, 'PildoraResumen');
    return PildoraResumen(
      id: id,
      titulo: textoDe(m['titulo']) ?? '',
      gancho: textoDe(m['gancho']) ?? '',
      nivel: enteroDe(m['nivel']) ?? 1,
      minutos: enteroDe(m['minutos']) ?? 2,
      imagenUrl: textoSinBlancos(m['imagenUrl']),
      rama: _opcional(m['rama'], RamaRef.fromJson),
      ruta: _opcional(m['ruta'], RutaRef.fromJson),
      estado: EstadoPildora.de(m['estado']),
      guardada: boolDe(m['guardada']) ?? false,
      version: enteroDe(m['version']) ?? 1,
    );
  }

  PildoraResumen copia({EstadoPildora? estado, bool? guardada}) =>
      PildoraResumen(
        id: id,
        titulo: titulo,
        gancho: gancho,
        nivel: nivel,
        minutos: minutos,
        imagenUrl: imagenUrl,
        rama: rama,
        ruta: ruta,
        estado: estado ?? this.estado,
        guardada: guardada ?? this.guardada,
        version: version,
      );
}

/// Un objeto anidado opcional: si no es válido, es `null` y no tumba al padre.
T? _opcional<T>(Object? v, T Function(Object?) lector) {
  if (mapaDe(v) == null) return null;
  try {
    return lector(v);
  } on FormatException {
    return null;
  }
}

/// Los resúmenes de una lista; el elemento sin `id` se salta.
List<PildoraResumen> resumenesDe(Object? json) {
  final salida = <PildoraResumen>[];
  for (final e in listaDe(json)) {
    try {
      salida.add(PildoraResumen.fromJson(e));
    } on FormatException {
      continue;
    }
  }
  return salida;
}

class Tarjeta {
  const Tarjeta({
    required this.orden,
    this.tipo = TipoTarjeta.contenido,
    this.texto = '',
    this.visualSvg,
    this.visualAnimado,
  });

  final int orden;
  final TipoTarjeta tipo;
  final String texto;
  final String? visualSvg;

  /// Un Lottie, en texto. Solo viene si hay también [visualSvg].
  final String? visualAnimado;

  factory Tarjeta.fromJson(Object? json) {
    final m = _mapaOError(json, 'Tarjeta');
    return Tarjeta(
      orden: enteroDe(m['orden']) ?? 0,
      tipo: TipoTarjeta.de(m['tipo']),
      texto: textoDe(m['texto']) ?? '',
      visualSvg: textoSinBlancos(m['visualSvg']),
      visualAnimado: textoSinBlancos(m['visualAnimado']),
    );
  }
}

class Fuente {
  const Fuente({this.titulo = '', this.autor, this.anio, this.url, this.tipo});

  final String titulo;
  final String? autor;
  final int? anio;
  final String? url;
  final String? tipo;

  factory Fuente.fromJson(Object? json) {
    final m = _mapaOError(json, 'Fuente');
    return Fuente(
      titulo: textoDe(m['titulo']) ?? '',
      autor: textoDe(m['autor']),
      anio: enteroDe(m['anio']),
      url: textoDe(m['url']),
      tipo: textoDe(m['tipo']),
    );
  }
}

class PildoraCompleta {
  const PildoraCompleta({
    required this.resumen,
    this.tipo = '',
    this.tarjetas = const [],
    this.fuentes = const [],
    this.autores = const [],
    this.audioUrl,
    this.audioSegundos,
    this.leida = false,
    this.retoInmediato,
  });

  final PildoraResumen resumen;
  final String tipo;
  final List<Tarjeta> tarjetas;
  final List<Fuente> fuentes;
  final List<String> autores;
  final String? audioUrl;
  final int? audioSegundos;
  final bool leida;
  final Reto? retoInmediato;

  /// La misma, con [guardada] cambiada.
  PildoraCompleta conGuardada(bool guardada) => PildoraCompleta(
    resumen: resumen.copia(guardada: guardada),
    tipo: tipo,
    tarjetas: tarjetas,
    fuentes: fuentes,
    autores: autores,
    audioUrl: audioUrl,
    audioSegundos: audioSegundos,
    leida: leida,
    retoInmediato: retoInmediato,
  );

  factory PildoraCompleta.fromJson(Object? json) {
    final m = _mapaOError(json, 'PildoraCompleta');
    final tarjetas = <Tarjeta>[];
    for (final t in listaDe(m['tarjetas'])) {
      if (mapaDe(t) != null) tarjetas.add(Tarjeta.fromJson(t));
    }
    // `sort` no es estable: se desempata por la posición de llegada.
    final conPos = [for (var i = 0; i < tarjetas.length; i++) (i, tarjetas[i])]
      ..sort((a, b) {
        final c = a.$2.orden.compareTo(b.$2.orden);
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    final fuentes = <Fuente>[
      for (final f in listaDe(m['fuentes']))
        if (mapaDe(f) != null) Fuente.fromJson(f),
    ];
    return PildoraCompleta(
      resumen: PildoraResumen._deMapa(m),
      tipo: textoDe(m['tipo']) ?? '',
      tarjetas: [for (final p in conPos) p.$2],
      fuentes: fuentes,
      autores: listaDe(m['autores']).whereType<String>().toList(),
      audioUrl: textoSinBlancos(m['audioUrl']),
      audioSegundos: enteroDe(m['audioSegundos']),
      leida: boolDe(m['leida']) ?? false,
      retoInmediato: _opcional(m['retoInmediato'], Reto.fromJson),
    );
  }
}
