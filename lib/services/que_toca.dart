/// Lo que se le puede pedir a quien acaba de contestar un reto.
enum Peticion { avisos, guardar, avisosOtraVez, identidad, comoNosConociste }

/// Lo que se sabe del usuario para decidir qué pedirle.
class EstadoEntrada {
  const EstadoEntrada({
    required this.primerDia,
    required this.avisosPreguntados,
    required this.permisoDado,
    required this.identidadPendiente,
    required this.encuestaPendiente,
    this.invitado = false,
    this.racha = 0,
    this.ofrecidaCon3 = false,
    this.ofrecidaCon7 = false,
    this.guardarHoy = false,
    this.avisosOtraVezHecha = false,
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

  /// Usa la app sin cuenta.
  final bool invitado;

  /// Días de racha; 0 si no se sabe.
  final int racha;

  /// Ya se le ofreció guardar la cuenta con 3 días de racha.
  final bool ofrecidaCon3;

  /// Ya se le ofreció guardar la cuenta con 7 días de racha.
  final bool ofrecidaCon7;

  /// Hoy ya se le ofreció guardar la cuenta.
  final bool guardarHoy;

  /// Ya se le volvió a ofrecer avisar (la segunda y última vez).
  final bool avisosOtraVezHecha;
}

/// Qué toca pedir ahora, una sola cosa. El primer día, solo el aviso; desde el
/// segundo, guardar la cuenta (invitado con 3 y con 7 días de racha), los
/// avisos otra vez, el estilo y después la encuesta.
Peticion? queToca(EstadoEntrada e) {
  if (!e.avisosPreguntados && !e.permisoDado) return Peticion.avisos;
  if (e.primerDia) return null;
  if (e.invitado &&
      ((e.racha >= 7 && !e.ofrecidaCon7) ||
          (e.racha >= 3 && !e.ofrecidaCon3 && !e.ofrecidaCon7))) {
    return Peticion.guardar;
  }
  if (e.avisosPreguntados &&
      !e.permisoDado &&
      e.racha >= 3 &&
      !e.avisosOtraVezHecha &&
      !e.guardarHoy) {
    return Peticion.avisosOtraVez;
  }
  if (e.identidadPendiente) return Peticion.identidad;
  if (e.encuestaPendiente) return Peticion.comoNosConociste;
  return null;
}
