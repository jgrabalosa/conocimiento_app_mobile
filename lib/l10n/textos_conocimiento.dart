import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../widgets/muestra_conocimiento.dart';
import '../widgets/nori_bienvenida.dart';
import 'app_localizations.dart';

/// De dónde se abrió la hoja «Guarda a Nori» mientras está abierta; `null`
/// cuando no lo está. Cambia el texto de la hoja, que el core no deja elegir.
String? origenGuardarAbierto;

/// El texto de la hoja «Guarda a Nori» según [origenGuardarAbierto].
String textoGuardar(AppLocalizations l) => switch (origenGuardarAbierto) {
  'racha_3' => l.guardarRacha3,
  'racha_7' => l.guardarRacha7,
  _ => l.invitadoGuardarTexto,
};

/// Pone los textos de esta app donde el core pondría los de hábitos. Sin
/// llamarlo, a un invitado se le habla de «Nori y tus hábitos»: es obligatorio.
void registrarTextosConocimiento() {
  TextosApp.registrar(
    nombre: (c) => AppLocalizations.of(c)!.appNombre,
    lemaLogin: (c) => AppLocalizations.of(c)!.loginLema,
    actualizacionObligatoria: (c) =>
        AppLocalizations.of(c)!.actualizacionObligatoriaTexto,
    eliminarCuenta: (c) => AppLocalizations.of(c)!.eliminarCuentaCuerpo,
    pieBienvenida: (c) => AppLocalizations.of(c)!.bienvenidaPie,
    invitadoGuardar: (c) => textoGuardar(AppLocalizations.of(c)!),
    invitadoPerfil: (c) => AppLocalizations.of(c)!.invitadoPerfilTexto,
    invitadoBorrar: (c) => AppLocalizations.of(c)!.invitadoBorrarTexto,
    // El Nori con el libro del icono.
    noriBienvenida: (c) => const NoriBienvenidaConocimiento(),
    pestanas: pestanasConocimiento,
    muestraIdentidad: (_, id) => MuestraConocimiento(identidad: id),
  );
}

/// El texto de la pestaña de Nori: el nombre que le puso el usuario o, vacío o
/// en blanco, «Nori».
String textoPestanaNori(AppLocalizations l, String? nombre) {
  final n = nombre?.trim() ?? '';
  return n.isEmpty ? l.navNori : n;
}

/// Los destinos de la barra de abajo: los de `PestanaConocimiento` y, al final,
/// «Menú», que abre un panel en vez de cambiar de pestaña.
final List<PestanaDeApp> pestanasConocimiento = [
  (icono: LucideIcons.layers, texto: (c) => AppLocalizations.of(c)!.navMatch),
  (
    icono: LucideIcons.library,
    texto: (c) => AppLocalizations.of(c)!.navBiblioteca,
  ),
  (
    icono: LucideIcons.pawPrint,
    texto: (c) =>
        textoPestanaNori(AppLocalizations.of(c)!, nombreMascotaNotifier.value),
  ),
  (icono: LucideIcons.menu, texto: (c) => AppLocalizations.of(c)!.navMenu),
];
