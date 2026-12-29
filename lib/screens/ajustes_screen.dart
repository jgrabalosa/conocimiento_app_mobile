import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../services/ajustes_lectura.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/letra_lectura.dart';
import '../theme/papel.dart';
import '../widgets/ajuste_aviso.dart';
import '../widgets/hoja_lectura.dart';
import '../widgets/hoja_temas.dart';

/// Ajustes, con la forma de los de Norday Focus: el recordatorio, cómo se lee
/// («Aa») y los temas que salen en Match. Se llega desde el Menú.
class AjustesScreen extends StatelessWidget {
  const AjustesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.ajustesTitulo)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: FondoIdentidad.conTexto()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _cabecera(context, l.ajustesGrupoRecordatorio),
                const _Grupo(child: AjusteAviso()),
                _cabecera(context, l.ajustesGrupoLectura),
                const _Grupo(child: _Lectura()),
                _cabecera(context, l.navMatch),
                _Grupo(
                  child: FilaCuenta(
                    key: const ValueKey('ajustes_temas'),
                    icono: LucideIcons.slidersHorizontal,
                    etiqueta: l.temasTitulo,
                    ayuda: l.ajustesTemasAyuda,
                    alTocar: () => unawaited(mostrarHojaTemas(context)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cabecera(BuildContext context, String texto) => Padding(
    padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
    child: Semantics(
      header: true,
      child: Text(
        texto.toUpperCase(),
        semanticsLabel: texto,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: tokens(context).textMuted),
      ),
    ),
  );
}

class _Grupo extends StatelessWidget {
  const _Grupo({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SuperficieIdentidad(
    elegible: true,
    margen: const EdgeInsets.only(bottom: AppSpacing.md),
    child: child,
  );
}

/// El tamaño y el fondo de siempre, con una muestra de cómo queda.
class _Lectura extends StatelessWidget {
  const _Lectura();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final id = identidad(context);
    return ValueListenableBuilder<AjustesLectura>(
      valueListenable: AmbitoConocimiento.de(context).lectura,
      builder: (context, a, _) {
        final papel = papelDe(a.papel);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilaCuenta(
              key: const ValueKey('ajustes_lectura'),
              icono: LucideIcons.aLargeSmall,
              etiqueta: l.ajustesLectura,
              ayuda: l.ajustesLecturaAyuda,
              valor: nombreDePapel(l, a.papel),
              alTocar: () => unawaited(HojaLectura.mostrar(context)),
            ),
            const SizedBox(height: AppSpacing.sm),
            ExcludeSemantics(
              child: DecoratedBox(
                key: const ValueKey('ajustes_lectura_muestra'),
                decoration: ShapeDecoration(
                  color: papel.bg,
                  shape: formaIdentidad(
                    id,
                    radio: id.radioSecundario,
                    lado: BorderSide(color: tokens(context).aroVacio),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    l.ajustesLecturaMuestra,
                    style: LetraLectura(papel.text, factor: a.factor).cuerpo,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
