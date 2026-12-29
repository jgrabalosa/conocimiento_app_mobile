import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pregunta.dart';
import '../theme/color_rama.dart';
import '../theme/letra_lectura.dart';
import '../theme/papel.dart';
import 'caja_papel.dart';
import 'opcion_respuesta.dart';

/// «¿Tú qué crees?»: la pregunta de antes de leer. Sin respuesta buena, sin
/// nota y sin red: lo elegido vive en la pantalla de la píldora. No hace
/// scroll: va dentro de uno.
class TarjetaPregunta extends StatelessWidget {
  const TarjetaPregunta({
    super.key,
    required this.pregunta,
    required this.elegida,
    required this.rama,
    required this.alElegir,
  });

  final PreguntaPildora pregunta;

  /// El índice de la opción marcada, o `null`.
  final int? elegida;

  /// El color de la rama, ya ajustado (`colorDeRama`).
  final Color rama;
  final ValueChanged<int> alElegir;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tintas(context);
    final texto = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.preguntaAntetitulo,
          // A 7:1 sobre el papel, que es letra pequeña y en negrita.
          style: LetraLectura.en(
            context,
            ajustarContraste(rama, [t.bg, t.surface], minimo: 7),
          ).antetitulo,
        ),
        const SizedBox(height: AppSpacing.ms),
        Semantics(
          header: true,
          child: Text(
            pregunta.enunciado,
            style: LetraLectura.en(context, t.text).titular(
              texto.headlineMedium?.copyWith(color: t.text, height: 1.15),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final (i, opcion) in pregunta.opciones.indexed) ...[
          OpcionRespuesta(
            key: ValueKey('pregunta_opcion_$i'),
            texto: opcion.texto,
            estado: i == elegida ? EstadoOpcion.elegida : EstadoOpcion.normal,
            acento: rama,
            alPulsar: () => alElegir(i),
          ),
          const SizedBox(height: AppSpacing.ms),
        ],
        Text(
          pregunta.opciones.any((o) => o.autor != null)
              ? l.preguntaNotaAutores
              : l.preguntaNota,
          style: LetraLectura.en(context, t.textMuted).nota,
        ),
      ],
    );
  }
}

/// En la tarjeta final: lo que la persona pensaba al empezar, y si sigue ahí.
/// Tampoco sale del móvil.
class SigoPensando extends StatelessWidget {
  const SigoPensando({
    super.key,
    required this.opcion,
    required this.sigue,
    required this.rama,
    required this.alDecidir,
  });

  final OpcionPregunta opcion;

  /// `null` mientras no ha dicho nada.
  final bool? sigue;
  final Color rama;
  final ValueChanged<bool> alDecidir;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tintas(context);
    final autor = opcion.autor;
    return CajaPapel(
      elegible: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            autor == null ? l.sigoPensabas : l.sigoPensabasComo(autor),
            style: LetraLectura.en(
              context,
              ajustarContraste(rama, [t.bg, t.surface], minimo: 7),
            ).antetitulo,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l.sigoPregunta(opcion.texto),
            style: LetraLectura.en(context, t.text).mediana,
          ),
          const SizedBox(height: AppSpacing.ms),
          // Una debajo de otra si la letra grande no deja que quepan.
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _boton('sigo_si', l.sigoSi, true, t),
              _boton('sigo_no', l.sigoNo, false, t),
            ],
          ),
          if (sigue != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              liveRegion: true,
              child: Text(
                sigue! ? l.sigoRespuestaSi : l.sigoRespuestaNo,
                style: LetraLectura.en(context, t.textMuted).nota,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _boton(String clave, String rotulo, bool valor, TokensContextuales t) {
    final marcado = sigue == valor;
    return Semantics(
      selected: marcado,
      child: OutlinedButton(
        key: ValueKey(clave),
        style: OutlinedButton.styleFrom(
          foregroundColor: marcado ? rama : t.text,
          side: BorderSide(
            color: marcado ? rama : t.aroVacio,
            width: marcado ? 2 : 1,
          ),
        ),
        onPressed: () => alDecidir(valor),
        child: Text(rotulo),
      ),
    );
  }
}
