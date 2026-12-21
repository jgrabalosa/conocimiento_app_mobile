import 'json.dart';

/// El aviso diario: si está activo y a qué hora (`HH:mm`).
class AvisoDiario {
  const AvisoDiario({this.activo = true, this.hora = '20:00'});

  final bool activo;
  final String hora;

  factory AvisoDiario.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const AvisoDiario();
    return AvisoDiario(
      activo: boolDe(m['activo']) ?? true,
      hora: textoDe(m['hora']) ?? '20:00',
    );
  }

  Map<String, Object?> toJson() => {'activo': activo, 'hora': hora};

  AvisoDiario copia({bool? activo, String? hora}) =>
      AvisoDiario(activo: activo ?? this.activo, hora: hora ?? this.hora);
}
