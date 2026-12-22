import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../services/analytics_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import 'tarjeta_avisos.dart';

/// La segunda y última vez que se ofrece avisar, a quien dijo «Ahora no»: una
/// hoja con la misma tarjeta que el fin de la primera vez.
Future<void> mostrarHojaAvisos(BuildContext context, {required int usuarioId}) {
  final t = tokens(context);
  final id = identidad(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: t.surface,
    shape: formaIdentidad(id, radio: id.radioHero),
    builder: (_) => HojaAvisos(usuarioId: usuarioId),
  );
}

/// El contenido de la hoja. «Sí, avísame» pide el permiso (o, si el sistema ya
/// no pregunta, abre los ajustes) y «Ahora no» la cierra; las dos miden
/// `avisos_pregunta` con el sufijo `_2`.
class HojaAvisos extends StatefulWidget {
  const HojaAvisos({super.key, required this.usuarioId});

  final int usuarioId;

  @override
  State<HojaAvisos> createState() => _HojaAvisosState();
}

class _HojaAvisosState extends State<HojaAvisos> {
  bool _ocupada = false;

  Future<void> _aceptar() async {
    if (_ocupada) return;
    setState(() => _ocupada = true);
    final s = AmbitoConocimiento.de(context);
    final navegador = Navigator.of(context);
    var respuesta = 'denegado_2';
    try {
      if (await s.bloqueadoEnAjustes()) {
        await s.abrirAjustes();
      } else if (await s.pedirAvisos(widget.usuarioId)) {
        respuesta = 'si_2';
        try {
          final aviso = await s.api.aviso();
          if (!aviso.activo) {
            await s.api.guardarAviso(aviso.copia(activo: true));
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Avisos: no se pudo pedir otra vez: $e');
    }
    unawaited(AnalyticsConocimiento.avisosPregunta(respuesta));
    if (navegador.mounted) navegador.pop();
  }

  void _rechazar() {
    if (_ocupada) return;
    unawaited(AnalyticsConocimiento.avisosPregunta('no_2'));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: TarjetaAvisos(
        acento: tokens(context).primary,
        ocupada: _ocupada,
        alAceptar: () => unawaited(_aceptar()),
        alRechazar: _rechazar,
      ),
    ),
  );
}
