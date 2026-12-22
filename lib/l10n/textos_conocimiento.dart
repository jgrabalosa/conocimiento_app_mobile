import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'app_localizations.dart';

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
