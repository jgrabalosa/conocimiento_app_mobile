import 'package:flutter/widgets.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/textos_conocimiento.dart';
import 'arranque.dart';
import 'servicios_conocimiento.dart';

/// Los orígenes de la hoja «Guarda a Nori» que salen solos, con la racha.
const String origenRacha3 = 'racha_3';
const String origenRacha7 = 'racha_7';

/// Abre la hoja «Guarda a Nori» del core con el texto de [origen] (el de
/// siempre, salvo `racha_3` y `racha_7`) y, si queda guardada, avisa a la app.
/// Lo usan el Menú (`perfil`) y la salida del fin de una píldora.
Future<ResultadoGuardaANori?> guardarNoriDeLaApp(
  BuildContext context, {
  required String origen,
}) async {
  // Los servicios antes del `await`: al juntarse con otra cuenta el core
  // quita todas las pantallas, y el aviso es el que pasa las lecturas
  // pendientes.
  final s = AmbitoConocimiento.de(context);
  origenGuardarAbierto = origen;
  try {
    final r = await GuardaANori.mostrar(
      context,
      origen: origen,
      destinoTrasLogin: destinoTrasLogin,
    );
    if (r == ResultadoGuardaANori.guardada) s.avisarCuentaGuardada();
    return r;
  } finally {
    origenGuardarAbierto = null;
  }
}
