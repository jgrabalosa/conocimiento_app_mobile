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

/// El texto de la pestaña de Nori: el nombre que le puso el usuario o, vacío o
/// en blanco, «Nori».
String textoPestanaNori(AppLocalizations l, String? nombre) {
  final n = nombre?.trim() ?? '';
  return n.isEmpty ? l.navNori : n;
}

/// Los destinos de la barra de abajo: los de `PestanaConocimiento` y, al final,
/// «Menú», que abre un panel en vez de cambiar de pestaña.
final List<PestanaDeApp> pestanasConocimiento = [
  (icono: LucideIcons.sun, texto: (c) => AppLocalizations.of(c)!.navHoy),
  (
    icono: LucideIcons.pawPrint,
    texto: (c) =>
        textoPestanaNori(AppLocalizations.of(c)!, nombreMascotaNotifier.value),
  ),
  (
    icono: LucideIcons.compass,
    texto: (c) => AppLocalizations.of(c)!.navExplorar,
  ),
  (
    icono: LucideIcons.library,
    texto: (c) => AppLocalizations.of(c)!.navBiblioteca,
  ),
  (icono: LucideIcons.menu, texto: (c) => AppLocalizations.of(c)!.navMenu),
];
