import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../theme/barras_sistema.dart';

/// Abre el cuarto de Nori encima de lo que haya. La única forma de abrirlo en
/// la app: el Perfil, la Tienda, Apariencia y Hoy pasan por aquí.
Future<void> abrirCuartoNori(BuildContext context, {required int usuarioId}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CuartoNoriScreen(usuarioId: usuarioId),
      ),
    );

/// El cuarto de Nori, el mismo del core que en Norday Habits y Norday Focus,
/// con los textos de ayuda de esta app.
class CuartoNoriScreen extends StatelessWidget {
  const CuartoNoriScreen({super.key, required this.usuarioId});

  final int usuarioId;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Stack(
      fit: StackFit.expand,
      children: [
        MascotaScreen(
          usuarioId: usuarioId,
          disenoZona: true,
          ayudaAnimo: AyudaCampo(
            texto: t.mascotaAyudaAnimo,
            etiquetaSemantica: t.mascotaAyudaAnimoEtiqueta,
            superindice: true,
          ),
          ayudaXp: AyudaCampo(
            texto: t.mascotaAyudaXp,
            etiquetaSemantica: t.mascotaAyudaXpEtiqueta,
            superindice: true,
          ),
        ),
        // El techo del cuarto es crema en las tres identidades: la hora y la
        // batería, oscuras. Encima, porque manda la capa de delante.
        const FranjaBarraEstado(fondo: PaletaCuarto.techo),
      ],
    );
  }
}
