import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/match.dart';
import '../models/temas.dart';
import '../screens/entrada_screen.dart';
import '../screens/home_shell.dart';
import '../screens/pildora_screen.dart';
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
/// Quien llega nuevo (`TemasUsuario.nuevo`) elige su primera píldora en
/// [EntradaScreen]; los demás van al shell. Quien ya ha entrado antes en este móvil va directo,
/// con red o sin ella: lo del servidor se mira por detrás.
class PortalConocimiento extends StatefulWidget {
  const PortalConocimiento({super.key});

  @override
  State<PortalConocimiento> createState() => _PortalConocimientoState();
}

class _PortalConocimientoState extends State<PortalConocimiento> {
  /// `null` si ya había entrado: pasa sin preguntar.
  Future<TemasUsuario?>? _futuro;

  /// Ya ha pasado por la entrada: lo que hay aquí es el shell.
  bool _pasada = false;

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

  /// Elegida la primera: se abre por su portada, encima. El shell se monta aquí
  /// debajo cuando ella ya lo tapa, así que al cerrarla no hay más entrada, y
  /// con la píldora ya en «Por leer», para que Match no la vuelva a sacar.
  Future<void> _abrirPrimera(TemasUsuario temas, TarjetaMatch t) async {
    final s = AmbitoConocimiento.de(context);
    final ruta = MaterialPageRoute<void>(
      builder: (_) => PildoraScreen(pildoraId: t.id),
    );
    final cerrada = Navigator.of(context).push(ruta);
    unawaited(_darPorVista(s, temas));
    await Future.any([
      cerrada,
      Future.wait([
        _tapado(ruta.animation!),
        _porLeer(s, t.id).timeout(const Duration(seconds: 4), onTimeout: () {}),
      ]),
    ]);
    if (mounted) setState(() => _pasada = true);
  }

  /// La pantalla que entra ya ha acabado de entrar.
  static Future<void> _tapado(Animation<double> entra) {
    if (entra.isCompleted) return Future.value();
    final hecho = Completer<void>();
    void mirar(AnimationStatus estado) {
      if (!estado.isCompleted) return;
      entra.removeStatusListener(mirar);
      hecho.complete();
    }

    entra.addStatusListener(mirar);
    return hecho.future;
  }

  /// Como el corazón de Match: si se cierra sin leerla, espera allí.
  static Future<void> _porLeer(ServiciosConocimiento s, int id) async {
    try {
      await s.api.ponerEnCola(id);
      s.avisarCambio();
    } catch (e) {
      debugPrint('Entrada: no se pudo dejar por leer: $e');
    }
  }

  /// No vuelve a salir: en este móvil, por lo apuntado (el servidor lo daba por
  /// nuevo al abrir ([_entrar]); si no, al día siguiente sin red no podría
  /// pasar), y en los demás, porque guardar los temas es lo que dice que ya no es
  /// nuevo. Se mandan como están, todos encendidos. Si eso falla no se queda sin
  /// ninguno: para el servidor, quien no ha guardado nada los quiere todos.
  Future<void> _darPorVista(ServiciosConocimiento s, TemasUsuario temas) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(await _clave(s), true);
    try {
      await s.api.guardarTemas(temas.apagados);
    } catch (e) {
      debugPrint('Entrada: no se pudieron guardar los temas: $e');
    }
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
            !_pasada) {
          return EntradaScreen(
            temas: temas,
            alElegir: (t) => unawaited(_abrirPrimera(temas, t)),
            alNoHaber: () => setState(() => _pasada = true),
          );
        }
        return const HomeShell();
      },
    );
  }
}
