import 'json.dart';

/// Lo que gana el usuario con una lectura o una respuesta. Lo calcula el
/// servidor; la app solo lo enseña.
class Premio {
  const Premio({
    this.monedas = 0,
    this.xp = 0,
    this.logros = const [],
    this.topeAlcanzado = false,
  });

  final int monedas;
  final int xp;
  final List<String> logros;
  final bool topeAlcanzado;

  factory Premio.fromJson(Object? json) {
    final m = mapaDe(json);
    if (m == null) return const Premio();
    return Premio(
      monedas: enteroDe(m['monedas']) ?? 0,
      xp: enteroDe(m['xp']) ?? 0,
      logros: listaDe(m['logros']).whereType<String>().toList(),
      topeAlcanzado: boolDe(m['topeAlcanzado']) ?? false,
    );
  }

  Premio operator +(Premio otro) => Premio(
    monedas: monedas + otro.monedas,
    xp: xp + otro.xp,
    logros: [...logros, ...otro.logros],
    topeAlcanzado: topeAlcanzado || otro.topeAlcanzado,
  );

  /// Ni monedas ni XP.
  bool get vacio => monedas == 0 && xp == 0;
}
