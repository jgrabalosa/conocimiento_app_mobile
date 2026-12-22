import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import 'que_toca.dart';
import 'servicios_conocimiento.dart';

/// Cuántas veces se le ha ofrecido ya a este usuario elegir identidad aquí.
const String claveIdentidadOfrecida = 'conocimiento_identidad_ofrecida_';

/// Quien dice «Ahora no» puede arrepentirse: se le ofrece en otras dos
/// píldoras. Pasado un día sin elegir, el servidor le pone la de siempre.
const int vecesQueSeOfreceIdentidad = 3;

/// El día local (`yyyy-MM-dd`) del primer reto contestado, por usuario.
const String clavePrimerReto = 'conocimiento_primer_reto_';

/// Si ya se le preguntó por los avisos (dijo sí o no), por usuario.
const String claveAvisosPreguntado = 'conocimiento_avisos_preguntado_';

String _diaLocal(DateTime t) {
  final l = t.toLocal();
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${l.year.toString().padLeft(4, '0')}-${dos(l.month)}-${dos(l.day)}';
}

/// Apunta el día del primer reto contestado, una sola vez.
Future<void> apuntarPrimerReto(ServiciosConocimiento s, int usuarioId) async {
  final prefs = await SharedPreferences.getInstance();
  final clave = '$clavePrimerReto$usuarioId';
  if (prefs.containsKey(clave)) return;
  await prefs.setString(clave, _diaLocal(s.ahora()));
}

/// Apunta que ya se preguntó por los avisos.
Future<void> apuntarAvisosPreguntado(int usuarioId) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('$claveAvisosPreguntado$usuarioId', true);
}

/// Si hay que ofrecer los avisos ahora: sin preguntar y sin permiso. Apunta el
/// primer reto. `false` si algo falla.
Future<bool> tocanAvisos(ServiciosConocimiento s, int usuarioId) async {
  try {
    await apuntarPrimerReto(s, usuarioId);
    final prefs = await SharedPreferences.getInstance();
    final preguntados =
        prefs.getBool('$claveAvisosPreguntado$usuarioId') ?? false;
    final permiso = await s.permisoAvisos();
    return queToca(
          EstadoEntrada(
            primerDia: false,
            avisosPreguntados: preguntados,
            permisoDado: permiso,
            identidadPendiente: false,
            encuestaPendiente: false,
          ),
        ) ==
        Peticion.avisos;
  } catch (e) {
    debugPrint('Avisos: no se pudo decidir: $e');
    return false;
  }
}

/// Lo que se sabe del usuario para [queToca], o `null` si algo falla.
Future<EstadoEntrada?> estadoDeEntrada(
  ServiciosConocimiento s,
  int usuarioId,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final primero = prefs.getString('$clavePrimerReto$usuarioId');
    return EstadoEntrada(
      primerDia: primero == _diaLocal(s.ahora()),
      avisosPreguntados:
          prefs.getBool('$claveAvisosPreguntado$usuarioId') ?? false,
      permisoDado: await s.permisoAvisos(),
      identidadPendiente: await s.identidadPendiente(usuarioId),
      encuestaPendiente: await s.encuestaPendiente(),
    );
  } catch (e) {
    debugPrint('Entrada: no se pudo leer el estado: $e');
    return null;
  }
}

/// Si el usuario no tiene identidad y aún se le puede ofrecer. Sin red (o si
/// tarda), `false`. Nunca lanza.
Future<bool> identidadPendiente(int usuarioId) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final veces = prefs.getInt('$claveIdentidadOfrecida$usuarioId') ?? 0;
    if (veces >= vecesQueSeOfreceIdentidad) return false;
    final posee = await Equipamiento.cargarDeUsuarioSiSePuede(
      usuarioId,
    ).timeout(const Duration(seconds: 3), onTimeout: () => null);
    return posee == false;
  } catch (_) {
    return false;
  }
}

/// Lo que se pregunta al salir del fin de una píldora con su reto hecho: una
/// sola cosa, la que diga [queToca] entre la identidad y «¿Cómo nos
/// conociste?». El primer día, ninguna. Los avisos van en el fin, no aquí.
/// Las dos se pueden saltar, y la identidad se ofrece hasta tres veces.
/// Nunca bloquea: si algo falla, no se pregunta.
Future<void> preguntasDeEntrada(BuildContext context) async {
  final s = AmbitoConocimiento.de(context);
  final usuarioId = await s.usuarioActual();
  if (usuarioId == null || !context.mounted) return;
  final estado = await estadoDeEntrada(s, usuarioId);
  if (estado == null || !context.mounted) return;
  switch (queToca(estado)) {
    case Peticion.identidad:
      await s.ofrecerIdentidad(context, usuarioId);
    case Peticion.comoNosConociste:
      await s.preguntarComoNosConociste(context);
    case Peticion.avisos || null:
      break;
  }
}

/// Enseña la elección de identidad del core si el usuario no tiene ninguna y
/// no se le ha ofrecido ya tres veces. Sin red (o si tarda) no molesta: otra vez será.
/// Nunca lanza.
Future<void> ofrecerIdentidadSiFalta(
  BuildContext context,
  int usuarioId,
) async {
  final navegador = Navigator.of(context);
  try {
    final prefs = await SharedPreferences.getInstance();
    final clave = '$claveIdentidadOfrecida$usuarioId';
    final veces = prefs.getInt(clave) ?? 0;
    if (veces >= vecesQueSeOfreceIdentidad) return;
    final posee = await Equipamiento.cargarDeUsuarioSiSePuede(
      usuarioId,
    ).timeout(const Duration(seconds: 3), onTimeout: () => null);
    if (posee == null || !navegador.mounted) return;
    // (Misma regla que `identidadPendiente`, que mira sin enseñar.)
    if (!posee) {
      await navegador.push(
        MaterialPageRoute<void>(
          builder: (_) => IdentidadConSalida(usuarioId: usuarioId),
        ),
      );
    }
    await prefs.setInt(clave, posee ? vecesQueSeOfreceIdentidad : veces + 1);
  } catch (e) {
    debugPrint('Identidad: no se pudo ofrecer: $e');
  }
}

/// La elección de identidad del core, que no tiene salida (ni con el botón de
/// atrás, ni si el catálogo no carga), con un «Ahora no» encima. El `pop` de
/// aquí sí la cierra: su `PopScope` solo frena el gesto de atrás.
class IdentidadConSalida extends StatelessWidget {
  const IdentidadConSalida({super.key, required this.usuarioId});

  final int usuarioId;

  @override
  Widget build(BuildContext context) {
    void cerrar() => Navigator.of(context).pop();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const ValueKey('identidad_ahora_no'),
                onPressed: cerrar,
                child: Text(AppLocalizations.of(context)!.identidadAhoraNo),
              ),
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: EleccionIdentidadScreen(
                  usuarioId: usuarioId,
                  alElegir: cerrar,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
