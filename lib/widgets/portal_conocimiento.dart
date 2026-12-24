import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/temas.dart';
import '../screens/entrada_screen.dart';
import '../screens/home_shell.dart';
import '../services/api_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import 'error_carga.dart';

/// Este usuario ya entró alguna vez en este móvil: sin conexión se le deja
/// pasar. Por usuario.
const String claveHaEntrado = 'conocimiento_ha_entrado_';

/// Punto de entrada único tras login y tras restaurar sesión. Pregunta al
/// backend («Tus temas»), no a un dato del móvil: «cuenta recién creada» y
/// «primera vez en esta app» son cosas distintas cuando la cuenta se comparte
/// entre las apps de Norday.
///
/// Quien llega nuevo (`TemasUsuario.nuevo`) elige sus temas en [EntradaScreen];
/// los demás van al shell. Sin conexión, quien ya ha entrado antes pasa igual:
/// en la Biblioteca tiene lo suyo.
class PortalConocimiento extends StatefulWidget {
  const PortalConocimiento({super.key});

  @override
  State<PortalConocimiento> createState() => _PortalConocimientoState();
}

class _PortalConocimientoState extends State<PortalConocimiento> {
  /// `null` si no hay conexión pero puede pasar.
  Future<TemasUsuario?>? _futuro;

  /// Ya ha elegido sus temas, en esta misma entrada.
  bool _elegidos = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Aquí y no en `build`: `MaterialApp` se repinta al cambiar el tema
    // equipado, y cada vez saldría una petición nueva.
    _futuro ??= _entrar();
  }

  static Future<String> _clave(ServiciosConocimiento s) async =>
      '$claveHaEntrado${await s.usuarioActual() ?? 0}';

  Future<TemasUsuario?> _entrar() async {
    final s = AmbitoConocimiento.de(context);
    final prefs = await SharedPreferences.getInstance();
    final clave = await _clave(s);
    try {
      final temas = await s.api.temas();
      s.retosActivos = temas.retosActivos;
      if (!temas.nuevo) await prefs.setBool(clave, true);
      return temas;
    } catch (e) {
      if (esSinRed(e) && (prefs.getBool(clave) ?? false)) return null;
      rethrow;
    }
  }

  /// Recién elegidos sus temas: ya ha entrado. Se apunta aquí porque el
  /// servidor lo daba por nuevo al abrir ([_entrar]); si no, al día siguiente
  /// sin red no podría pasar.
  Future<void> _alEmpezar() async {
    setState(() => _elegidos = true);
    final s = AmbitoConocimiento.de(context);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(await _clave(s), true);
  }

  void _reintentar() => setState(() {
    _futuro = _entrar();
  });

  Widget _sobreFondo(Widget hijo) => Scaffold(
    body: Stack(
      children: [
        const Positioned.fill(child: FondoIdentidad()),
        SafeArea(child: hijo),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TemasUsuario?>(
      future: _futuro,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _sobreFondo(const Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return _sobreFondo(
            ErrorCarga(error: snapshot.error!, onReintentar: _reintentar),
          );
        }
        final temas = snapshot.data;
        // Sin temas publicados no hay nada que elegir.
        if (temas != null &&
            temas.nuevo &&
            temas.temas.isNotEmpty &&
            !_elegidos) {
          return EntradaScreen(temas: temas, alEmpezar: _alEmpezar);
        }
        return const HomeShell();
      },
    );
  }
}
