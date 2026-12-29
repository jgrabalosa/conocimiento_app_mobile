import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../widgets/portal_conocimiento.dart';
import 'crashlytics_service.dart';
import 'servicios_conocimiento.dart';

/// Adónde va el core cuando la sesión ya es buena. `mostrarOnboarding` se
/// ignora: dice que la cuenta es nueva, no que falten las ramas de esta app.
/// Eso lo decide [PortalConocimiento] preguntando al backend.
Widget destinoTrasLogin(BuildContext context, bool mostrarOnboarding) =>
    const PortalConocimiento();

/// Adónde va el invitado que entra desde la bienvenida: a la app. La identidad
/// se le ofrece después de su primer reto (`preguntasDeEntrada`); hasta
/// entonces ve la de serie.
Widget destinoTrasInvitado(
  BuildContext context,
  bool esNuevo,
  bool? posee,
  int usuarioId,
) => const PortalConocimiento();

Widget bienvenida() => const BienvenidaScreen(
  destinoTrasLogin: destinoTrasLogin,
  destinoTrasInvitado: destinoTrasInvitado,
);

/// Cierra la sesión y deja solo la bienvenida.
Future<void> cerrarSesion(BuildContext context) async {
  final navegador = Navigator.of(context);
  // Sin esperar: si se están bajando, primero acaban.
  unawaited(AmbitoConocimiento.de(context).copias.borrarTodo());
  await ApiServiceCore.logout();
  navegador.pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => bienvenida()),
    (_) => false,
  );
}

/// El servidor ya no admite la sesión (un 401): ha caducado, se ha cambiado la
/// contraseña en otro móvil o la cuenta se ha borrado desde otra app. El core ya
/// la ha quitado de este; aquí se va al login con el aviso, y lo guardado para
/// leer sin conexión se borra, como al cerrar sesión: la cuenta puede no volver.
void alPerderSesion(ServiciosConocimiento s) {
  unawaited(s.copias.borrarTodo());
  nordayNavigatorKey.currentState?.pushAndRemoveUntil(
    MaterialPageRoute<void>(
      builder: (_) => const LoginScreen(
        destinoTrasLogin: destinoTrasLogin,
        sesionCaducada: true,
      ),
    ),
    (_) => false,
  );
}

/// Entrar solo con el invitado que guarda este móvil. Copiado de Norday Focus.
class ArranqueInvitado {
  const ArranqueInvitado._();

  @visibleForTesting
  static Future<({Usuario usuario, bool esNuevo, bool? posee})> Function()
  entrar = SesionInvitado.entrarComoInvitadoEnLaApp;

  @visibleForTesting
  static Future<bool> Function() hayInvitadoGuardado =
      ApiServiceCore.hayInvitadoGuardado;

  @visibleForTesting
  static void restaurar() {
    entrar = SesionInvitado.entrarComoInvitadoEnLaApp;
    hayInvitadoGuardado = ApiServiceCore.hayInvitadoGuardado;
  }

  /// `null` si no hay invitado guardado o si no se ha podido entrar (sin
  /// red): entonces se abre la bienvenida.
  static Future<({Usuario usuario, bool esNuevo, bool? posee})?>
  intentar() async {
    try {
      if (!await hayInvitadoGuardado()) return null;
      return await entrar();
    } catch (_) {
      return null;
    }
  }
}

/// Registra el móvil para los avisos si el permiso ya está dado. Nunca lanza.
@visibleForTesting
Future<void> Function(int usuarioId) registrarMovil = _registrarMovil;

Future<void> _registrarMovil(int usuarioId) async {
  try {
    await NotificacionesService.registrarSiHayPermiso(usuarioId);
  } catch (e) {
    debugPrint('Avisos: no se pudo registrar el móvil: $e');
  }
}

/// Lo que el arranque averigua antes de decidir adónde ir.
class Sesion {
  const Sesion({
    this.usuarioId,
    this.caducada = false,
    this.actualizar = false,
  });

  /// `null`: sin sesión.
  final int? usuarioId;

  /// Había sesión, pero ya no vale: al login, con el aviso.
  final bool caducada;

  /// La versión instalada está por debajo de la mínima.
  final bool actualizar;
}

Future<Sesion> comprobarSesion() async {
  // Sin esperar a la red: decide la última versión mínima que se supo,
  // y si el servidor la ha subido, la pantalla de actualizar sale al contestar.
  if (await VersionMinimaService.hayQueActualizarAlArrancar()) {
    return const Sesion(actualizar: true);
  }
  if (await ApiServiceCore.descartarSesionCaducada()) {
    return const Sesion(caducada: true);
  }
  // El token va cifrado, fuera de SharedPreferences: solo lo da el core.
  final usuario = await ApiServiceCore.getUsuarioLocal();
  final id = usuario?['usuarioId'];
  if (id is int && id > 0) {
    // Pinta la identidad y las prendas que sabe el móvil y pregunta por detrás.
    // Sin esperar: aquí nadie se queda parado por no tener identidad, y lo del
    // móvil está puesto antes de que acabe la animación.
    unawaited(Equipamiento.cargarAlArrancar(id));
    // El login ya registra el móvil para los avisos; esto cubre a quien abre
    // la app con la sesión guardada. No pide el permiso.
    unawaited(registrarMovil(id));
    unawaited(CrashlyticsService.identificarUsuario(id));
    return Sesion(usuarioId: id);
  }
  final invitado = await ArranqueInvitado.intentar();
  return Sesion(usuarioId: invitado?.usuario.usuarioId);
}

/// La pantalla que toca según [sesion]. Con `actualizar` no se llama.
Widget destinoDe(BuildContext context, Sesion sesion) {
  if (sesion.usuarioId != null) return const PortalConocimiento();
  if (sesion.caducada) {
    return const LoginScreen(
      destinoTrasLogin: destinoTrasLogin,
      sesionCaducada: true,
    );
  }
  return bienvenida();
}
