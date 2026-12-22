/// Lo que se le puede pedir a quien acaba de contestar un reto.
enum Peticion { avisos, identidad, comoNosConociste }

/// Lo que se sabe del usuario para decidir qué pedirle.
class EstadoEntrada {
  const EstadoEntrada({
    required this.primerDia,
    required this.avisosPreguntados,
    required this.permisoDado,
    required this.identidadPendiente,
    required this.encuestaPendiente,
  });

  /// El día de su primer reto contestado es hoy.
  final bool primerDia;

  /// Ya se le ofreció avisar (dijo sí o no).
  final bool avisosPreguntados;

  /// El sistema ya deja avisar.
  final bool permisoDado;

  /// No tiene identidad y aún se le puede ofrecer.
  final bool identidadPendiente;

  /// «¿Cómo nos conociste?» sin hacer en este móvil.
  final bool encuestaPendiente;
}

/// Qué toca pedir ahora, una sola cosa. El primer día, solo el aviso; desde el
/// segundo, el estilo y después la encuesta.
Peticion? queToca(EstadoEntrada e) {
  if (!e.avisosPreguntados && !e.permisoDado) return Peticion.avisos;
  if (e.primerDia) return null;
  if (e.identidadPendiente) return Peticion.identidad;
  if (e.encuestaPendiente) return Peticion.comoNosConociste;
  return null;
}
