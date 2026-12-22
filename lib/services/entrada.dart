import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import 'servicios_conocimiento.dart';

/// Cuántas veces se le ha ofrecido ya a este usuario elegir identidad aquí.
const String claveIdentidadOfrecida = 'conocimiento_identidad_ofrecida_';

/// Quien dice «Ahora no» puede arrepentirse: se le ofrece en otras dos
/// píldoras. Pasado un día sin elegir, el servidor le pone la de siempre.
const int vecesQueSeOfreceIdentidad = 3;

/// Lo que se pregunta a quien llega nuevo, después de su primer reto y no
/// antes de leer: la identidad y «¿Cómo nos conociste?». Las dos se pueden
/// saltar, y la identidad se ofrece hasta tres veces; ya hechas, vuelve enseguida sin enseñar nada.
Future<void> preguntasDeEntrada(BuildContext context) async {
  final s = AmbitoConocimiento.de(context);
  final usuarioId = await s.usuarioActual();
  if (!context.mounted) return;
  if (usuarioId != null) await s.ofrecerIdentidad(context, usuarioId);
  if (!context.mounted) return;
  await s.preguntarComoNosConociste(context);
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
