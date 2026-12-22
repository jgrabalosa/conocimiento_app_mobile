import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../widgets/nori_bienvenida.dart';
import 'app_localizations.dart';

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
    invitadoGuardar: (c) => AppLocalizations.of(c)!.invitadoGuardarTexto,
    invitadoPerfil: (c) => AppLocalizations.of(c)!.invitadoPerfilTexto,
    invitadoBorrar: (c) => AppLocalizations.of(c)!.invitadoBorrarTexto,
    // El Nori con el libro del icono.
    noriBienvenida: (c) => const NoriBienvenidaConocimiento(),
    pestanas: pestanasConocimiento,
  );
}

/// Las pestañas de la barra de abajo, en el orden de `PestanaConocimiento`.
final List<PestanaDeApp> pestanasConocimiento = [
  (icono: LucideIcons.sun, texto: (c) => AppLocalizations.of(c)!.navHoy),
  (
    icono: LucideIcons.compass,
    texto: (c) => AppLocalizations.of(c)!.navExplorar,
  ),
  (icono: LucideIcons.layers, texto: (c) => AppLocalizations.of(c)!.navMatch),
  (
    icono: LucideIcons.library,
    texto: (c) => AppLocalizations.of(c)!.navBiblioteca,
  ),
  (
    icono: LucideIcons.userRound,
    texto: (c) => AppLocalizations.of(c)!.navPerfil,
  ),
];
