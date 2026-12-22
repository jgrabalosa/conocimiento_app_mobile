import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// El fondo sobre el que se lee. `aJuego` es el de la identidad equipada.
enum Papel { aJuego, claro, sepia, oscuro }

/// Cómo se lee en este móvil: el tamaño de la letra y el papel. Va con los ojos
/// y el móvil, no con la cuenta: cerrar sesión no lo borra.
@immutable
class AjustesLectura {
  const AjustesLectura({this.paso = pasoDeSerie, this.papel = Papel.aJuego});

  /// El cuerpo de la píldora en cada paso.
  static const List<double> cuerpos = [17, 20, 23, 27, 32];

  /// El de serie: 20, lo que ya había.
  static const int pasoDeSerie = 1;

  static const int pasoMayor = 4;

  /// De 0 a 4.
  final int paso;
  final Papel papel;

  double get cuerpo => cuerpos[paso];

  /// Cuánto se agranda la letra de lectura respecto a 20.
  double get factor => cuerpo / 20;

  AjustesLectura copia({int? paso, Papel? papel}) => AjustesLectura(
    paso: (paso ?? this.paso).clamp(0, pasoMayor),
    papel: papel ?? this.papel,
  );

  @override
  bool operator ==(Object other) =>
      other is AjustesLectura && other.paso == paso && other.papel == papel;

  @override
  int get hashCode => Object.hash(paso, papel);
}

const String clavePasoLectura = 'conocimiento_lectura_paso';
const String clavePapelLectura = 'conocimiento_lectura_papel';

/// Lee lo guardado. Un valor que no se entiende, o un fallo, es lo de serie.
Future<AjustesLectura> leerAjustesLectura() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final paso = prefs.getInt(clavePasoLectura);
    final nombre = prefs.getString(clavePapelLectura);
    return AjustesLectura(
      paso: paso != null && paso >= 0 && paso <= AjustesLectura.pasoMayor
          ? paso
          : AjustesLectura.pasoDeSerie,
      papel:
          Papel.values.where((p) => p.name == nombre).firstOrNull ??
          Papel.aJuego,
    );
  } catch (e) {
    debugPrint('Lectura: no se pudo leer: $e');
    return const AjustesLectura();
  }
}

/// Guarda; si falla, se queda en lo que hay en pantalla y ya está.
Future<void> guardarAjustesLectura(AjustesLectura a) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(clavePasoLectura, a.paso);
    await prefs.setString(clavePapelLectura, a.papel.name);
  } catch (e) {
    debugPrint('Lectura: no se pudo guardar: $e');
  }
}
