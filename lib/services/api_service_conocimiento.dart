import 'dart:convert';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import '../models/categoria_conocimiento.dart';
import '../models/preferencia_categoria.dart';

/// Disparadores: los endpoints que sí saben de píldoras, categorías y
/// preferencias. Todo lo genérico —sesión, usuario, gamificación, tienda,
/// mascota— vive en `ApiServiceCore`, dentro de norday_flutter_core.
///
/// Se apoya en la tubería del motor ([ApiServiceCore.enviar], `verificar`,
/// `parsear`) para que un fallo de red se clasifique igual aquí que allí:
/// las pantallas solo ven `ApiException`.
///
/// Ningún método lleva `usuarioId`: el backend saca al usuario del token, y
/// pasárselo además solo abriría la puerta a que no coincidieran.
///
/// Queda solo lo que usa el onboarding hasta que se rehaga.
class ApiServiceConocimiento {
  static const String _baseUrl = ApiServiceCore.baseUrl;

  // ── Categorías y preferencias ──────────────────────────
  static Future<List<CategoriaConocimiento>> getCategorias() async {
    final headers = await ApiServiceCore.getHeaders();
    final response = await ApiServiceCore.enviar(
      () => ApiServiceCore.cliente.get(
        Uri.parse('$_baseUrl/conocimiento/categorias'),
        headers: headers,
      ),
    );
    ApiServiceCore.verificar(response);
    return ApiServiceCore.parsear(() {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => CategoriaConocimiento.fromJson(json)).toList();
    });
  }

  static Future<List<PreferenciaCategoria>> getPreferencias() async {
    final headers = await ApiServiceCore.getHeaders();
    final response = await ApiServiceCore.enviar(
      () => ApiServiceCore.cliente.get(
        Uri.parse('$_baseUrl/conocimiento/preferencias'),
        headers: headers,
      ),
    );
    ApiServiceCore.verificar(response);
    return ApiServiceCore.parsear(() {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => PreferenciaCategoria.fromJson(json)).toList();
    });
  }

  /// Manda la lista COMPLETA, no un parche: el backend rechaza con 400 si no
  /// queda al menos una categoría en QUIERE. Devuelve la lista ya actualizada,
  /// así que no hace falta un GET detrás.
  static Future<List<PreferenciaCategoria>> actualizarPreferencias(
    List<PreferenciaCategoria> nuevas,
  ) async {
    final headers = await ApiServiceCore.getHeaders();
    final response = await ApiServiceCore.enviar(
      () => ApiServiceCore.cliente.put(
        Uri.parse('$_baseUrl/conocimiento/preferencias'),
        headers: headers,
        body: jsonEncode(nuevas.map((p) => p.toJson()).toList()),
      ),
    );
    ApiServiceCore.verificar(response);
    return ApiServiceCore.parsear(() {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => PreferenciaCategoria.fromJson(json)).toList();
    });
  }
}
