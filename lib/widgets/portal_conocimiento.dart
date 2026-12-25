import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/temas.dart';
import '../screens/entrada_screen.dart';
import '../screens/home_shell.dart';
import '../services/servicios_conocimiento.dart';
import 'error_carga.dart';

/// Este usuario ya entró alguna vez en este móvil: pasa sin esperar al
/// servidor. Por usuario.
const String claveHaEntrado = 'conocimiento_ha_entrado_';

/// Lo último que dijo el servidor de los retos (`TemasUsuario.retosActivos`).
/// Por usuario.
const String claveRetosActivos = 'conocimiento_retos_activos_';

/// Punto de entrada único tras login y tras restaurar sesión. Pregunta al
/// backend («Tus temas»), no a un dato del móvil: «cuenta recién creada» y
/// «primera vez en esta app» son cosas distintas cuando la cuenta se comparte
/// entre las apps de Norday.
///
/// Quien llega nuevo (`TemasUsuario.nuevo`) elige sus temas en [EntradaScreen];
/// los demás van al shell. Quien ya ha entrado antes en este móvil va directo,
/// con red o sin ella (P11, D-157): lo del servidor se mira por detrás.
class PortalConocimiento extends StatefulWidget {
  const PortalConocimiento({super.key});

  @override
  State<PortalConocimiento> createState() => _PortalConocimientoState();
}

class _PortalConocimientoState extends State<PortalConocimiento> {
  /// `null` si ya había entrado: pasa sin preguntar.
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
    final usuario = await s.usuarioActual() ?? 0;
    if (prefs.getBool('$claveHaEntrado$usuario') ?? false) {
      s.retosActivos = prefs.getBool('$claveRetosActivos$usuario') ?? false;
      unawaited(_ponerAlDia(s, usuario));
      return null;
    }
    final temas = await _preguntar(s, usuario);
    if (!temas.nuevo) await prefs.setBool('$claveHaEntrado$usuario', true);
    return temas;
  }

  /// Los temas del servidor; de paso, se apunta lo de los retos.
  static Future<TemasUsuario> _preguntar(
    ServiciosConocimiento s,
    int usuario,
  ) async {
    final temas = await s.api.temas();
    s.retosActivos = temas.retosActivos;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$claveRetosActivos$usuario', temas.retosActivos);
    return temas;
  }

  /// Por detrás de quien ya está dentro: si falla, otra vez será.
  static Future<void> _ponerAlDia(ServiciosConocimiento s, int usuario) async {
    try {
      await _preguntar(s, usuario);
    } catch (e) {
      debugPrint('Entrada: no se pudo poner al día: $e');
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
