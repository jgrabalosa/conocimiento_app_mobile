/// El texto de una tarjeta de contenido, leído: arriba puede traer una línea
/// `### Antetítulo` y otra `## Titular`; lo demás es el cuerpo, en Markdown.
class TextoTarjeta {
  const TextoTarjeta({this.antetitulo, this.titular, this.cuerpo = ''});

  factory TextoTarjeta.leer(String texto) {
    final lineas = texto.replaceAll('\r\n', '\n').split('\n');
    String? antetitulo;
    String? titular;
    var i = 0;
    for (; i < lineas.length; i++) {
      final linea = lineas[i].trim();
      if (linea.isEmpty) continue;
      if (antetitulo == null && titular == null && linea.startsWith('### ')) {
        antetitulo = linea.substring(4).trim();
      } else if (titular == null && linea.startsWith('## ')) {
        titular = linea.substring(3).trim();
      } else {
        break;
      }
    }
    return TextoTarjeta(
      antetitulo: antetitulo,
      titular: titular,
      cuerpo: lineas.skip(i).join('\n').trim(),
    );
  }

  final String? antetitulo;
  final String? titular;
  final String cuerpo;

  /// Los del cuerpo, separados por una línea en blanco.
  List<String> get parrafos => _parrafos(cuerpo);
}

List<String> _parrafos(String texto) => [
  for (final p in texto.replaceAll('\r\n', '\n').split(RegExp(r'\n[ \t]*\n')))
    if (p.trim().isNotEmpty) p.trim(),
];

/// El texto de la tarjeta final: la idea y, aparte, el párrafo que empieza por
/// `**Cómo aplicarlo hoy:**` y lo que va detrás de `**De dónde sale:**`, si los
/// hay, sin esas entradillas.
class TextoFinal {
  const TextoFinal({required this.idea, this.aplicarlo, this.deDonde});

  factory TextoFinal.leer(String texto) {
    final idea = <String>[];
    final deDonde = <String>[];
    String? aplicarlo;
    var enFuentes = false;
    for (final parrafo in _parrafos(texto)) {
      if (enFuentes) {
        deDonde.add(parrafo);
        continue;
      }
      if (_fuentes.firstMatch(parrafo) case final marca?) {
        enFuentes = true;
        final resto = parrafo.substring(marca.end);
        if (resto.isNotEmpty) deDonde.add(resto);
        continue;
      }
      final marca = _entradilla.firstMatch(parrafo);
      if (marca == null || aplicarlo != null) {
        idea.add(parrafo);
        continue;
      }
      final resto = parrafo.substring(marca.end);
      if (resto.isEmpty) continue;
      // Pasa a ir debajo de su título: con mayúscula.
      aplicarlo = resto[0].toUpperCase() + resto.substring(1);
    }
    return TextoFinal(
      idea: idea.join('\n\n'),
      aplicarlo: aplicarlo,
      deDonde: deDonde.isEmpty ? null : deDonde.join('\n\n'),
    );
  }

  static RegExp _marca(String nombre) => RegExp(
    '^\\*\\*\\s*$nombre\\s*:?\\s*\\*\\*\\s*:?\\s*',
    caseSensitive: false,
  );
  static final _entradilla = _marca('cómo aplicarlo hoy');
  static final _fuentes = _marca('de dónde sale');

  final String idea;
  final String? aplicarlo;

  /// Qué viene de cada fuente, qué es nuestro y sus «ojo», en Markdown. Sale en
  /// «De dónde sale», con las fuentes.
  final String? deDonde;
}
