import 'json.dart';

/// «Estoicismo 3/12»: cómo va un subtema. [total] son todas sus píldoras,
/// también las que aún no le salen.
class CuentaSubtema {
  const CuentaSubtema({
    required this.id,
    this.titulo = '',
    this.leidas = 0,
    this.total = 0,
  });

  final int id;
  final String titulo;
  final int leidas;
  final int total;

  /// `null` si falta, no es un objeto o no lleva `id`.
  static CuentaSubtema? deJson(Object? json) {
    final m = mapaDe(json);
    final id = enteroDe(m?['id']);
    if (m == null || id == null) return null;
    return CuentaSubtema(
      id: id,
      titulo: textoDe(m['titulo']) ?? '',
      leidas: enteroDe(m['leidas']) ?? 0,
      total: enteroDe(m['total']) ?? 0,
    );
  }
}

/// Un subtema en «Tus temas».
class Subtema {
  const Subtema({required this.cuenta, this.descripcion, this.elegido = true});

  final CuentaSubtema cuenta;
  final String? descripcion;

  /// Si le sale en Match.
  final bool elegido;

  int get id => cuenta.id;
}

/// Un tema con sus subtemas, en el orden del servidor.
class Tema {
  const Tema({
    required this.id,
    this.codigo = '',
    this.nombre = '',
    this.descripcion,
    this.color,
    this.subtemas = const [],
  });

  final int id;
  final String codigo;
  final String nombre;
  final String? descripcion;
  final String? color;
  final List<Subtema> subtemas;
}

/// «Tus temas»: qué hay y qué quiere el usuario.
class TemasUsuario {
  const TemasUsuario({
    this.nuevo = false,
    this.retosActivos = false,
    this.temas = const [],
  });

  /// Aún no ha elegido temas ni ha leído nada en esta app.
  final bool nuevo;

  /// Si se enseña lo de los retos (la bandeja, el freno...). Lo dice el
  /// servidor.
  final bool retosActivos;
  final List<Tema> temas;

  Iterable<Subtema> get subtemas => temas.expand((t) => t.subtemas);

  /// Los ids de los que no quiere.
  Set<int> get apagados => {
    for (final s in subtemas)
      if (!s.elegido) s.id,
  };

  /// Un tema o un subtema sin `id` se salta; un tema sin subtemas, también.
  factory TemasUsuario.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const TemasUsuario();
    final temas = <Tema>[];
    for (final t in listaDe(m['temas']).map(mapaDe).nonNulls) {
      final id = enteroDe(t['id']);
      final subtemas = [
        for (final s in listaDe(t['subtemas']).map(mapaDe).nonNulls)
          if (CuentaSubtema.deJson(s) case final cuenta?)
            Subtema(
              cuenta: cuenta,
              descripcion: textoDe(s['descripcion']),
              elegido: boolDe(s['elegido']) ?? true,
            ),
      ];
      if (id == null || subtemas.isEmpty) continue;
      temas.add(
        Tema(
          id: id,
          codigo: textoDe(t['codigo']) ?? '',
          nombre: textoDe(t['nombre']) ?? '',
          descripcion: textoDe(t['descripcion']),
          color: textoDe(t['color']),
          subtemas: subtemas,
        ),
      );
    }
    return TemasUsuario(
      nuevo: boolDe(m['nuevo']) ?? false,
      retosActivos: boolDe(m['retosActivos']) ?? false,
      temas: temas,
    );
  }
}
