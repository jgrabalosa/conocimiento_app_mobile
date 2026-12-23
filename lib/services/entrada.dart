import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../widgets/hoja_avisos.dart';
import 'guardar_nori.dart';
import 'que_toca.dart';
import 'servicios_conocimiento.dart';

/// Cuántas veces se le ha ofrecido ya a este usuario elegir identidad aquí.
const String claveIdentidadOfrecida = 'conocimiento_identidad_ofrecida_';

/// Quien dice «Ahora no» puede arrepentirse: se le ofrece en otras dos
/// píldoras. Pasado un día sin elegir, el servidor le pone la de siempre.
const int vecesQueSeOfreceIdentidad = 3;

/// El día local (`yyyy-MM-dd`) de la primera píldora completa, por usuario. La
/// clave lleva el nombre de cuando pedía un reto: cambiarla lo volvería a contar.
const String clavePrimeraLectura = 'conocimiento_primer_reto_';

/// Si ya se le preguntó por los avisos (dijo sí o no), por usuario.
const String claveAvisosPreguntado = 'conocimiento_avisos_preguntado_';

String _diaLocal(DateTime t) {
  final l = t.toLocal();
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${l.year.toString().padLeft(4, '0')}-${dos(l.month)}-${dos(l.day)}';
}

/// Apunta el día de la primera píldora completa, una sola vez.
Future<void> apuntarPrimeraLectura(
  ServiciosConocimiento s,
  int usuarioId,
) async {
  final prefs = await SharedPreferences.getInstance();
  final clave = '$clavePrimeraLectura$usuarioId';
  if (prefs.containsKey(clave)) return;
  await prefs.setString(clave, _diaLocal(s.ahora()));
}

/// Apunta que ya se preguntó por los avisos.
Future<void> apuntarAvisosPreguntado(int usuarioId) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('$claveAvisosPreguntado$usuarioId', true);
}

/// Si hay que ofrecer los avisos ahora: sin preguntar y sin permiso. Apunta la
/// primera vez. `false` si algo falla.
Future<bool> tocanAvisos(ServiciosConocimiento s, int usuarioId) async {
  try {
    await apuntarPrimeraLectura(s, usuarioId);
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

/// Qué se ofreció de guardar la cuenta, por usuario: el día de la última
/// vez (`dia:yyyy-MM-dd`) y, después, `3` y/o `7`.
const String claveGuardar = 'conocimiento_guardar_';

/// Si ya se le volvió a ofrecer avisar (la segunda y última vez), por usuario.
const String claveAvisosOtraVez = 'conocimiento_avisos_otra_vez_';

/// Apunta que se ofreció guardar la cuenta con [racha] días (3 o 7), hoy.
/// Se llama antes de abrir la hoja: cerrarla sin elegir también cuenta.
Future<void> apuntarGuardarOfrecido(
  ServiciosConocimiento s,
  int usuarioId,
  int racha,
) async {
  final prefs = await SharedPreferences.getInstance();
  final clave = '$claveGuardar$usuarioId';
  final marca = racha >= 7 ? '7' : '3';
  final antes = prefs.getStringList(clave) ?? const <String>[];
  await prefs.setStringList(clave, [
    'dia:${_diaLocal(s.ahora())}',
    ...antes.where((e) => !e.startsWith('dia:') && e != marca),
    marca,
  ]);
}

/// Apunta que ya se volvió a ofrecer avisar.
Future<void> apuntarAvisosOtraVez(int usuarioId) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('$claveAvisosOtraVez$usuarioId', true);
}

/// Si es invitado. Si no se sabe, `false`: no se ofrece guardar a ciegas.
Future<bool> _esInvitado() async {
  try {
    return await ApiServiceCore.esInvitado();
  } catch (_) {
    return false;
  }
}

/// Lo que se sabe del usuario para [queToca], o `null` si algo falla. [racha]
/// son los días de racha tras la lectura; 0 si no se sabe.
Future<EstadoEntrada?> estadoDeEntrada(
  ServiciosConocimiento s,
  int usuarioId, {
  int racha = 0,
}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final primero = prefs.getString('$clavePrimeraLectura$usuarioId');
    final guardar = prefs.getStringList('$claveGuardar$usuarioId') ?? const [];
    return EstadoEntrada(
      primerDia: primero == _diaLocal(s.ahora()),
      avisosPreguntados:
          prefs.getBool('$claveAvisosPreguntado$usuarioId') ?? false,
      permisoDado: await s.permisoAvisos(),
      identidadPendiente: await s.identidadPendiente(usuarioId),
      encuestaPendiente: await s.encuestaPendiente(),
      invitado: await _esInvitado(),
      racha: racha,
      ofrecidaCon3: guardar.contains('3'),
      ofrecidaCon7: guardar.contains('7'),
      guardarHoy: guardar.contains('dia:${_diaLocal(s.ahora())}'),
      avisosOtraVezHecha:
          prefs.getBool('$claveAvisosOtraVez$usuarioId') ?? false,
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

/// Lo que se pregunta al salir del fin de una píldora completa: una
/// sola cosa, la que diga [queToca]: guardar la cuenta (a un invitado, con 3 y
/// con 7 días de [racha]), los avisos otra vez, la identidad o «¿Cómo nos
/// conociste?». El primer día, ninguna. Los avisos de la primera vez van en el
/// fin, no aquí. Todas se pueden saltar, y la identidad se ofrece hasta tres
/// veces. Nunca bloquea: si algo falla, no se pregunta.
Future<void> preguntasDeEntrada(BuildContext context, {int racha = 0}) async {
  final s = AmbitoConocimiento.de(context);
  final usuarioId = await s.usuarioActual();
  if (usuarioId == null || !context.mounted) return;
  final estado = await estadoDeEntrada(s, usuarioId, racha: racha);
  if (estado == null || !context.mounted) return;
  switch (queToca(estado)) {
    case Peticion.guardar:
      final origen = racha >= 7 ? origenRacha7 : origenRacha3;
      await apuntarGuardarOfrecido(s, usuarioId, racha);
      if (!context.mounted) return;
      await s.guardarNori(context, origen: origen);
    case Peticion.avisosOtraVez:
      await apuntarAvisosOtraVez(usuarioId);
      if (!context.mounted) return;
      await mostrarHojaAvisos(context, usuarioId: usuarioId);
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
