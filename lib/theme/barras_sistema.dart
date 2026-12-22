import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'color_rama.dart';

/// Las barras del sistema (la hora arriba y los botones de Android abajo), sin
/// fondo propio: detrás sigue la app. Los iconos, claros u oscuros según lo
/// que tengan debajo: [arriba] y [abajo].
///
/// `systemNavigationBarContrastEnforced: false` es lo importante: sin ella,
/// Android pone un velo casi negro detrás de los tres botones y la barra de la
/// app se ve cortada.
SystemUiOverlayStyle estiloBarras({
  required Color arriba,
  required Color abajo,
}) {
  Brightness iconos(Color fondo) => sobreRama(fondo).computeLuminance() > 0.5
      ? Brightness.light
      : Brightness.dark;
  final hora = iconos(arriba);
  return SystemUiOverlayStyle(
    statusBarColor: const Color(0x00000000),
    statusBarIconBrightness: hora,
    statusBarBrightness: hora == Brightness.light
        ? Brightness.dark
        : Brightness.light,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarColor: const Color(0x00000000),
    systemNavigationBarDividerColor: const Color(0x00000000),
    systemNavigationBarIconBrightness: iconos(abajo),
    systemNavigationBarContrastEnforced: false,
  );
}

/// [estiloBarras] para [child], donde no lo cambie una pantalla de dentro.
class BarrasSistema extends StatelessWidget {
  const BarrasSistema({
    super.key,
    required this.arriba,
    required this.abajo,
    required this.child,
  });

  final Color arriba;
  final Color abajo;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: estiloBarras(arriba: arriba, abajo: abajo),
    child: child,
  );
}
