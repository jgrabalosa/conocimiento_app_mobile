import 'json.dart';
import 'pildora.dart';
import 'texto_tarjeta.dart';

/// La idea de una píldora ya leída, para preguntar «¿Te acuerdas?» otro día
/// (P12, D-157). Vive solo en el móvil: ni cuenta, ni puntúa, ni llega al
/// servidor.
class Recuerdo {
  const Recuerdo({
    required this.pildoraId,
    required this.titulo,
    required this.gancho,
    required this.idea,
    required this.dia,
    this.color,
  });

  final int pildoraId;
  final String titulo;

  /// La pregunta de la portada: con ella se intenta recordar.
  final String gancho;

  /// La frase final, «Quédate con esto».
  final String idea;

  /// El día (local) en que se leyó.
  final DateTime dia;

  /// El de su tema.
  final String? color;

  /// Pasados estos días ya no se pregunta.
  static const int caducidad = 7;

  static DateTime _dia(DateTime t) {
    final l = t.toLocal();
    return DateTime(l.year, l.month, l.day);
  }

  /// La de [p]; `null` si no trae una idea final.
  static Recuerdo? de(PildoraCompleta p, DateTime ahora) {
    for (final t in p.tarjetas) {
      if (t.tipo != TipoTarjeta.ultima) continue;
      final idea = TextoFinal.leer(t.texto).idea;
      if (idea.isEmpty) continue;
      return Recuerdo(
        pildoraId: p.resumen.id,
        titulo: p.resumen.titulo,
        gancho: p.resumen.gancho,
        idea: idea,
        dia: _dia(ahora),
        color: p.resumen.rama?.color,
      );
    }
    return null;
  }

  /// Desde el día siguiente y durante [caducidad] días.
  bool toca(DateTime ahora) {
    // Con UTC, un cambio de hora no quita ni pone un día.
    final hoy = _dia(ahora);
    final dias = DateTime.utc(
      hoy.year,
      hoy.month,
      hoy.day,
    ).difference(DateTime.utc(dia.year, dia.month, dia.day)).inDays;
    return dias >= 1 && dias <= caducidad;
  }

  Map<String, Object?> aJson() => {
    'pildora': pildoraId,
    'titulo': titulo,
    'gancho': gancho,
    'idea': idea,
    'dia': dia.toIso8601String(),
    'color': color,
  };

  static Recuerdo deJson(Object? json) {
    final m = mapaDe(json);
    final id = enteroDe(m?['pildora']);
    final idea = textoSinBlancos(m?['idea']);
    final dia = DateTime.tryParse(textoDe(m?['dia']) ?? '');
    if (m == null || id == null || idea == null || dia == null) {
      throw const FormatException('Recuerdo incompleto');
    }
    return Recuerdo(
      pildoraId: id,
      titulo: textoDe(m['titulo']) ?? '',
      gancho: textoDe(m['gancho']) ?? '',
      idea: idea,
      dia: dia,
      color: textoDe(m['color']),
    );
  }
}
