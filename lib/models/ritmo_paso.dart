import 'dart:math' as math;

/// A qué ritmo se cuenta un paso: el dibujo espera a que se empiece a leer su
/// frase y no acaba antes de que dé tiempo a leerla. Sin esto se mueve mientras
/// se lee, y nadie lo ve.
class RitmoPaso {
  const RitmoPaso({required this.leer, required this.espera});

  /// Para la [frase] (Markdown). En el [primero] de la tarjeta aún no hay nada
  /// dibujado: casi no se espera.
  factory RitmoPaso.de(String frase, {bool primero = false}) {
    final palabras = RegExp(
      r'[\p{L}\p{N}]+',
      unicode: true,
    ).allMatches(frase).length;
    final leer = 0.4 + palabras / _palabrasPorSegundo;
    return RitmoPaso(
      leer: leer,
      espera: primero ? 0.3 : (leer * 0.35).clamp(0.3, 1.3),
    );
  }

  /// Leyendo sin prisa en el móvil.
  static const double _palabrasPorSegundo = 3.3;

  /// Lo más que se frena: por debajo de la mitad, parece atascado.
  static const double _minima = 0.5;

  /// Los segundos que se tarda en leer la frase.
  final double leer;

  /// Los segundos que el dibujo se queda quieto antes de empezar.
  final double espera;

  /// La velocidad a la que contar un dibujo que dura [segundos]: 1 es la suya.
  /// Se frena para acabar poco después de haberla leído; nunca se acelera.
  double velocidad(double segundos) =>
      (segundos / math.max(leer + 0.6 - espera, 0.1)).clamp(_minima, 1.0);
}
