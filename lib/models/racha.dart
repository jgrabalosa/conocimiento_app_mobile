import 'json.dart';

class Racha {
  const Racha({
    this.dias = 0,
    this.hoyCuenta = false,
    this.protectores = 0,
    this.protegidaAyer = false,
  });

  final int dias;
  final bool hoyCuenta;

  /// Los que tiene guardados; los cuenta el servidor.
  final int protectores;

  /// Ayer no pasó y un protector salvó la racha.
  final bool protegidaAyer;

  factory Racha.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const Racha();
    return Racha(
      dias: enteroDe(m['dias']) ?? 0,
      hoyCuenta: boolDe(m['hoyCuenta']) ?? false,
      protectores: enteroDe(m['protectores']) ?? 0,
      protegidaAyer: boolDe(m['protegidaAyer']) ?? false,
    );
  }
}
