/// Una opción de «¿Tú qué crees?», con el autor que pensaba así si lo hay.
typedef OpcionPregunta = ({String texto, String? autor});

/// La tarjeta `PREGUNTA` ya leída: la pregunta y sus opciones. Ninguna es la
/// buena.
class PreguntaPildora {
  const PreguntaPildora({required this.enunciado, required this.opciones});

  final String enunciado;
  final List<OpcionPregunta> opciones;

  /// Lee el texto de la tarjeta: la pregunta y, debajo, una línea
  /// `- opción | Autor` por opción (`| Autor` es opcional). Sin pregunta o con
  /// menos de dos opciones da `null`, y la píldora se la salta.
  static PreguntaPildora? de(String texto) {
    final enunciado = <String>[];
    final opciones = <OpcionPregunta>[];
    for (final cruda in texto.split('\n')) {
      final linea = cruda.trim();
      if (linea.isEmpty) continue;
      if (!linea.startsWith('- ')) {
        // Lo que venga detrás de las opciones no es de la pregunta.
        if (opciones.isEmpty) enunciado.add(linea);
        continue;
      }
      final cuerpo = linea.substring(2).trim();
      final corte = cuerpo.lastIndexOf('|');
      final opcion = (corte < 0 ? cuerpo : cuerpo.substring(0, corte)).trim();
      final autor = corte < 0 ? '' : cuerpo.substring(corte + 1).trim();
      if (opcion.isEmpty) continue;
      opciones.add((texto: opcion, autor: autor.isEmpty ? null : autor));
    }
    if (enunciado.isEmpty || opciones.length < 2) return null;
    return PreguntaPildora(enunciado: enunciado.join(' '), opciones: opciones);
  }
}
