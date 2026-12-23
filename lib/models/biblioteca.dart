import 'json.dart';
import 'temas.dart';

/// Cómo está una píldora en la colección.
enum EstadoCelda {
  leida,
  porLeer,

  /// Aún no la tiene: ni el título se sabe.
  tapada;

  static EstadoCelda de(Object? v) => switch (v) {
    'LEIDA' => leida,
    'POR_LEER' => porLeer,
    _ => tapada,
  };
}

/// Una píldora de la rejilla.
class Celda {
  const Celda({
    required this.id,
    required this.estado,
    this.abierta = true,
    this.titulo = '',
    this.minutos,
    this.guardada = false,
    this.version = 1,
    this.portadaSvg,
  });

  final int id;
  final EstadoCelda estado;

  /// De una tapada, si le puede salir ya en Match.
  final bool abierta;
  final String titulo;
  final int? minutos;
  final bool guardada;
  final int version;
  final String? portadaSvg;

  Celda comoLeida() => Celda(
    id: id,
    estado: EstadoCelda.leida,
    titulo: titulo,
    minutos: minutos,
    guardada: guardada,
    version: version,
    portadaSvg: portadaSvg,
  );

  static Celda? deJson(Object? json) {
    final m = mapaDe(json);
    final id = enteroDe(m?['id']);
    if (m == null || id == null) return null;
    return Celda(
      id: id,
      estado: EstadoCelda.de(m['estado']),
      abierta: boolDe(m['abierta']) ?? true,
      titulo: textoDe(m['titulo']) ?? '',
      minutos: enteroDe(m['minutos']),
      guardada: boolDe(m['guardada']) ?? false,
      version: enteroDe(m['version']) ?? 1,
      portadaSvg: textoSinBlancos(m['portadaSvg']),
    );
  }
}

/// Una de las medallas de un subtema: [cuarto], de 1 a 4; [pildoras], cuántas
/// hay que leer; [logro], su código en Logros.
class MedallaSubtema {
  const MedallaSubtema({
    required this.cuarto,
    this.pildoras = 0,
    this.conseguida = false,
    this.logro,
  });

  final int cuarto;
  final int pildoras;
  final bool conseguida;
  final String? logro;

  static MedallaSubtema? deJson(Object? json) {
    final m = mapaDe(json);
    final cuarto = enteroDe(m?['cuarto']);
    if (m == null || cuarto == null || cuarto < 1 || cuarto > 4) return null;
    return MedallaSubtema(
      cuarto: cuarto,
      pildoras: enteroDe(m['pildoras']) ?? 0,
      conseguida: boolDe(m['conseguida']) ?? false,
      logro: textoSinBlancos(m['logro']),
    );
  }
}

/// La colección de un subtema.
class Coleccion {
  const Coleccion({
    required this.cuenta,
    this.elegido = true,
    this.retirado = false,
    this.medallas = const [],
    this.celdas = const [],
  });

  final CuentaSubtema cuenta;

  /// Si le sale en Match.
  final bool elegido;

  /// Ya no se publica: solo queda lo que leyó.
  final bool retirado;
  final List<MedallaSubtema> medallas;

  /// Leídas, por leer y tapadas, en ese orden.
  final List<Celda> celdas;

  Coleccion conLeidas(Set<int> ids) {
    bool nueva(Celda c) => ids.contains(c.id);
    final n = celdas.where(nueva).length;
    if (n == 0) return this;
    return Coleccion(
      cuenta: CuentaSubtema(
        id: cuenta.id,
        titulo: cuenta.titulo,
        leidas: cuenta.leidas + n,
        total: cuenta.total,
      ),
      elegido: elegido,
      retirado: retirado,
      medallas: medallas,
      celdas: [
        ...celdas.where((c) => c.estado == EstadoCelda.leida),
        for (final c in celdas.where(nueva)) c.comoLeida(),
        ...celdas.where((c) => c.estado != EstadoCelda.leida && !nueva(c)),
      ],
    );
  }

  /// Tiene algo suyo: alguna leída o por leer.
  bool get tieneAlgo => celdas.any((c) => c.estado != EstadoCelda.tapada);
}

/// Un tema con las colecciones de sus subtemas.
class TemaColeccion {
  const TemaColeccion({
    required this.id,
    this.codigo = '',
    this.nombre = '',
    this.color,
    this.colecciones = const [],
  });

  final int id;
  final String codigo;
  final String nombre;
  final String? color;
  final List<Coleccion> colecciones;
}

/// Una píldora y el tema al que pertenece, para pintarla con su color.
typedef CeldaConTema = ({Celda celda, TemaColeccion tema});

class Biblioteca {
  const Biblioteca({this.porLeer = const [], this.temas = const []});

  /// Los ids de las que tiene por leer, la más reciente primero.
  final List<int> porLeer;
  final List<TemaColeccion> temas;

  /// Las que tiene por leer, con su tema, en su orden.
  List<CeldaConTema> get porLeerConTema {
    final todas = <int, CeldaConTema>{
      for (final t in temas)
        for (final s in t.colecciones)
          for (final c in s.celdas) c.id: (celda: c, tema: t),
    };
    return [for (final id in porLeer) ?todas[id]];
  }

  /// La misma, dando por leídas esas que tenía por leer: las que se han acabado
  /// sin conexión y el servidor aún no sabe. Las medallas las da él.
  Biblioteca conLeidas(Set<int> ids) {
    final nuevas = porLeer.where(ids.contains).toSet();
    if (nuevas.isEmpty) return this;
    return Biblioteca(
      porLeer: [
        for (final id in porLeer)
          if (!nuevas.contains(id)) id,
      ],
      temas: [
        for (final t in temas)
          TemaColeccion(
            id: t.id,
            codigo: t.codigo,
            nombre: t.nombre,
            color: t.color,
            colecciones: [for (final s in t.colecciones) s.conLeidas(nuevas)],
          ),
      ],
    );
  }

  /// Lo que no se entiende se salta.
  factory Biblioteca.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const Biblioteca();
    final temas = <TemaColeccion>[];
    for (final t in listaDe(m['temas']).map(mapaDe).nonNulls) {
      final id = enteroDe(t['id']);
      if (id == null) continue;
      temas.add(
        TemaColeccion(
          id: id,
          codigo: textoDe(t['codigo']) ?? '',
          nombre: textoDe(t['nombre']) ?? '',
          color: textoDe(t['color']),
          colecciones: [
            for (final s in listaDe(t['subtemas']).map(mapaDe).nonNulls)
              if (CuentaSubtema.deJson(s) case final cuenta?)
                Coleccion(
                  cuenta: cuenta,
                  elegido: boolDe(s['elegido']) ?? true,
                  retirado: boolDe(s['retirado']) ?? false,
                  medallas: listaDe(
                    s['medallas'],
                  ).map(MedallaSubtema.deJson).nonNulls.toList(),
                  celdas: listaDe(
                    s['pildoras'],
                  ).map(Celda.deJson).nonNulls.toList(),
                ),
          ],
        ),
      );
    }
    return Biblioteca(
      porLeer: listaDe(m['porLeer']).map(enteroDe).nonNulls.toList(),
      temas: temas,
    );
  }
}
