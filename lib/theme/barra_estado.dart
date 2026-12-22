import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

/// El color de los iconos de la barra de estado (la hora, la batería). Solo
/// eso: la barra de navegación de Android no se toca.
SystemUiOverlayStyle estiloBarraEstado({required bool iconosOscuros}) =>
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconosOscuros
          ? Brightness.dark
          : Brightness.light,
      // iOS lo dice al revés: el brillo de lo que hay debajo.
      statusBarBrightness: iconosOscuros ? Brightness.light : Brightness.dark,
    );

/// El que toca sobre el fondo de la identidad: oscuros en Dulce (papel claro),
/// claros en Profundidad y Neotokyo+.
SystemUiOverlayStyle estiloBarraEstadoDe(TokensContextuales t) =>
    estiloBarraEstado(
      iconosOscuros:
          ThemeData.estimateBrightnessForColor(t.bg) == Brightness.light,
    );

/// Una franja invisible del alto de la barra de estado que manda sobre lo que
/// diga la pantalla de debajo. Va la última en un [Stack].
class FranjaBarraEstado extends StatelessWidget {
  const FranjaBarraEstado({super.key, required this.iconosOscuros});

  final bool iconosOscuros;

  @override
  Widget build(BuildContext context) => Positioned(
    top: 0,
    left: 0,
    right: 0,
    height: MediaQuery.paddingOf(context).top,
    child: IgnorePointer(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: estiloBarraEstado(iconosOscuros: iconosOscuros),
        child: const SizedBox.expand(),
      ),
    ),
  );
}
