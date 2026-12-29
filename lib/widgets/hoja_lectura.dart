import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../services/ajustes_lectura.dart';
import '../services/analytics_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/letra_lectura.dart';
import '../theme/papel.dart';

/// Cómo se llama cada fondo.
String nombreDePapel(AppLocalizations l, Papel papel) => switch (papel) {
  Papel.aJuego => l.lecturaPapelAJuego,
  Papel.claro => l.lecturaPapelClaro,
  Papel.sepia => l.lecturaPapelSepia,
  Papel.oscuro => l.lecturaPapelOscuro,
};

/// «Aa»: el tamaño de la letra y el fondo, y nada más. Lo que se elige se ve al
/// momento detrás y se recuerda en este móvil.
class HojaLectura extends StatelessWidget {
  const HojaLectura({super.key, required this.ajustes});

  final ValueNotifier<AjustesLectura> ajustes;

  /// Abre la hoja, sin oscurecer lo de detrás. Al cerrarla, si algo ha cambiado,
  /// lo mide (una vez).
  static Future<void> mostrar(BuildContext context) async {
    final servicios = AmbitoConocimiento.de(context);
    final antes = servicios.lectura.value;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      barrierColor: Colors.transparent,
      builder: (_) => HojaLectura(ajustes: servicios.lectura),
    );
    final despues = servicios.lectura.value;
    if (despues != antes) {
      unawaited(
        AnalyticsConocimiento.lecturaAjuste(despues.paso, despues.papel.name),
      );
    }
  }

  /// La clave de cada muestra de papel.
  static Key clavePapel(Papel p) => ValueKey('lectura_papel_${p.name}');

  static const Key claveMenor = ValueKey('lectura_menor');
  static const Key claveMayor = ValueKey('lectura_mayor');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final servicios = AmbitoConocimiento.de(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: ValueListenableBuilder<AjustesLectura>(
        valueListenable: ajustes,
        builder: (context, a, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(l.lecturaAjustes, style: texto.headlineSmall),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l.lecturaTamano, style: texto.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            _tamano(context, l, a, servicios),
            const SizedBox(height: AppSpacing.lg),
            Text(l.lecturaPapel, style: texto.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            _papeles(context, l, a, servicios),
          ],
        ),
      ),
    );
  }

  Widget _tamano(
    BuildContext context,
    AppLocalizations l,
    AjustesLectura a,
    ServiciosConocimiento s,
  ) {
    final texto = Theme.of(context).textTheme;
    final t = tokens(context);
    const total = 5;
    Widget boton(Key clave, String etiqueta, TextStyle? estilo, int delta) =>
        IconButton(
          key: clave,
          tooltip: etiqueta,
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          onPressed:
              (a.paso + delta < 0 || a.paso + delta > AjustesLectura.pasoMayor)
              ? null
              // Lo de ahora, no lo de este fotograma: dos toques seguidos
              // suman dos pasos.
              : () => s.ajustarLectura(
                  s.lectura.value.copia(paso: s.lectura.value.paso + delta),
                ),
          icon: ExcludeSemantics(
            // Es un dibujo de la letra, no letra: no crece.
            child: Text('A', style: estilo, textScaler: TextScaler.noScaling),
          ),
        );
    return Row(
      children: [
        boton(claveMenor, l.lecturaMenor, texto.bodySmall, -1),
        Expanded(
          child: Semantics(
            label: l.lecturaPaso(a.paso + 1, total),
            excludeSemantics: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < total; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    child: DecoratedBox(
                      key: ValueKey('lectura_punto_$i'),
                      decoration: ShapeDecoration(
                        shape: CircleBorder(
                          side: BorderSide(color: t.primaryTrazo, width: 2),
                        ),
                        color: i == a.paso ? t.primaryTrazo : null,
                      ),
                      child: const SizedBox.square(dimension: 12),
                    ),
                  ),
              ],
            ),
          ),
        ),
        boton(claveMayor, l.lecturaMayor, texto.headlineSmall, 1),
      ],
    );
  }

  Widget _papeles(
    BuildContext context,
    AppLocalizations l,
    AjustesLectura a,
    ServiciosConocimiento s,
  ) {
    // Con la letra grande, de dos en dos.
    final grande = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final porFila = grande ? 2 : 4;
    final todos = Papel.values;
    return Column(
      children: [
        for (var i = 0; i < todos.length; i += porFila) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = i; j < i + porFila; j++) ...[
                if (j > i) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _Muestra(
                    key: clavePapel(todos[j]),
                    papel: todos[j],
                    nombre: nombreDePapel(l, todos[j]),
                    elegida: a.papel == todos[j],
                    alElegir: () => s.ajustarLectura(
                      s.lectura.value.copia(papel: todos[j]),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// Un papel, con su color, «Aa» y su nombre debajo.
class _Muestra extends StatelessWidget {
  const _Muestra({
    super.key,
    required this.papel,
    required this.nombre,
    required this.elegida,
    required this.alElegir,
  });

  final Papel papel;
  final String nombre;
  final bool elegida;
  final VoidCallback alElegir;

  @override
  Widget build(BuildContext context) {
    final t = tokens(context);
    final p = papelDe(papel);
    final id = identidad(context);
    final forma = formaIdentidad(
      id,
      radio: id.radioSecundario,
      lado: BorderSide(
        color: elegida ? t.primaryTrazo : t.aroVacio,
        width: elegida ? 2 : 1,
      ),
    );
    return Semantics(
      button: true,
      selected: elegida,
      label: nombre,
      excludeSemantics: true,
      onTap: alElegir,
      child: Column(
        children: [
          DecoratedBox(
            decoration: ShapeDecoration(shape: forma, color: p.bg),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: alElegir,
                customBorder: forma,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                        horizontal: AppSpacing.sm,
                      ),
                      child: Center(
                        child: Text(
                          'Aa',
                          style: LetraLectura(
                            p.text,
                          ).cuerpo.copyWith(height: 1),
                        ),
                      ),
                    ),
                    if (elegida)
                      Positioned(
                        top: AppSpacing.xs,
                        right: AppSpacing.xs,
                        child: Icon(LucideIcons.check, size: 16, color: p.text),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            nombre,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}
