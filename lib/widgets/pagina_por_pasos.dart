import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/guion_dibujo.dart';
import '../models/pildora.dart';
import '../models/ritmo_paso.dart';
import '../models/texto_tarjeta.dart';
import '../theme/color_rama.dart';
import '../theme/letra_lectura.dart';
import '../theme/papel.dart';
import 'escena_por_pasos.dart';
import 'escena_propia.dart';
import 'texto_pildora.dart';
import 'visual_animado.dart';

/// Lo que se ve en una tarjeta que va por pasos: una animación o un dibujo hecho
/// con código.
sealed class EscenaDeTarjeta {
  const EscenaDeTarjeta();
}

class EscenaLottie extends EscenaDeTarjeta {
  const EscenaLottie(this.composicion, this.guion);

  final LottieComposition composicion;
  final GuionDibujo guion;
}

class EscenaConCodigo extends EscenaDeTarjeta {
  const EscenaConCodigo(this.compartido, this.tarjeta);

  final DibujoCompartido compartido;

  /// Cuál de las del dibujo, desde 0.
  final int tarjeta;
}

/// Una tarjeta que se cuenta toque a toque: tantos párrafos como pasos tiene su
/// animación, y cada toque trae el siguiente.
class TarjetaPorPasos {
  const TarjetaPorPasos._(
    this.escena,
    this.frases, {
    this.antetitulo,
    this.titular,
  });

  final EscenaDeTarjeta escena;

  /// Una por paso, en Markdown.
  final List<String> frases;
  final String? antetitulo;
  final String? titular;

  int get pasos => frases.length;

  /// `null` si no va por pasos (sin animación, sin marcas, rota, con otro número de
  /// párrafos o con un dibujo que no está en [dibujos]): se enseña como cualquier
  /// tarjeta.
  static TarjetaPorPasos? de(Tarjeta tarjeta, DibujosDePildora dibujos) {
    final json = tarjeta.visualAnimado;
    if (tarjeta.tipo != TipoTarjeta.contenido || json == null) return null;
    // Las de siempre no llevan marcas: ni se abren.
    if (!json.contains('paso-1')) return null;
    final leido = TextoTarjeta.leer(tarjeta.texto);
    final frases = leido.parrafos;
    final guion = GuionDibujo.leer(json);
    if (guion == null || guion.pasos.length != frases.length) return null;
    final EscenaDeTarjeta escena;
    if (DibujoPedido.leer(json) case final pedido?) {
      final dibujo = dibujos[pedido.nombre];
      if (dibujo == null) return null;
      escena = EscenaConCodigo(dibujo, pedido.tarjeta);
    } else {
      final composicion = leerAnimacion(json);
      if (composicion == null) return null;
      escena = EscenaLottie(composicion, guion);
    }
    return TarjetaPorPasos._(
      escena,
      frases,
      antetitulo: leido.antetitulo,
      titular: leido.titular,
    );
  }
}

/// La [tarjeta] en uno de sus pasos: el titular, la escena a todo el ancho, por
/// qué paso va, su frase y qué se puede tocar. La frase va pegada a su dibujo, y
/// lo que sobre queda debajo; si falta sitio, cede la escena. Tocar en cualquier
/// sitio sigue.
class PaginaPorPasos extends StatefulWidget {
  const PaginaPorPasos({
    super.key,
    required this.tarjeta,
    required this.paso,
    required this.rama,
    required this.alSeguir,
    this.colorRama,
    this.entero = false,
    this.activa = true,
    this.grande = false,
  });

  final TarjetaPorPasos tarjeta;

  /// Desde 0.
  final int paso;

  /// El de la rama, legible sobre el papel.
  final Color rama;

  /// El de la rama tal como llega (`#RRGGBB`), para la escena.
  final String? colorRama;
  final VoidCallback alSeguir;

  /// Ver [EscenaPorPasos.entero].
  final bool entero;
  final bool activa;

  /// Con la letra muy grande no cabe todo: la escena cede sitio al texto.
  final bool grande;

  @override
  State<PaginaPorPasos> createState() => _PaginaPorPasosState();
}

class _PaginaPorPasosState extends State<PaginaPorPasos> {
  /// El paso en el que ya se ha jugado, si se ha hecho.
  int? _jugado;

  /// Lo que dice un dibujo hecho con código que se puede hacer ahora.
  String _pistaPropia = '';

  @override
  void didUpdateWidget(PaginaPorPasos anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.paso != widget.paso) _jugado = null;
  }

  @override
  Widget build(BuildContext context) {
    final tarjeta = widget.tarjeta;
    final t = tintas(context);
    final letra = Theme.of(context).textTheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Quien usa TalkBack sigue con el botón.
      excludeFromSemantics: true,
      onTap: widget.alSeguir,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _columna(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (tarjeta.antetitulo case final antetitulo?)
                  Text(
                    antetitulo,
                    style: LetraLectura.en(context, _ramaLegible(t)).antetitulo,
                  ),
                if (tarjeta.titular case final titular?)
                  Semantics(
                    header: true,
                    child: Text(
                      titular,
                      style: LetraLectura.en(context, t.text).titular(
                        letra.headlineMedium?.copyWith(
                          color: t.text,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            // Lo que sobre en un móvil alto, casi todo debajo y algo encima:
            // nunca entre el dibujo y su frase.
            child: Align(
              alignment: const Alignment(0, -0.7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(child: _escena(context)),
                  const SizedBox(height: AppSpacing.sm),
                  _puntos(t),
                  const SizedBox(height: AppSpacing.ms),
                  _columna(_frases(context)),
                  const SizedBox(height: AppSpacing.sm),
                  _columna(_pista(context, t)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _ramaLegible(TokensContextuales t) =>
      // 7:1 sobre el papel, que es letra pequeña.
      ajustarContraste(widget.rama, [t.bg, t.surface], minimo: 7);

  /// Lo que se lee, con su margen y a lo ancho de una columna.
  Widget _columna(Widget hijo) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: LetraLectura.anchoColumna),
        child: SizedBox(width: double.infinity, child: hijo),
      ),
    ),
  );

  Widget _escena(BuildContext context) {
    final (:enmarcada, :colores) = escenaDe(context, widget.colorRama);
    final escena = widget.tarjeta.escena;
    final ritmo = RitmoPaso.de(
      widget.tarjeta.frases[widget.paso],
      primero: widget.paso == 0,
    );
    return CustomSingleChildLayout(
      delegate: _AltoEscena(
        minimo: widget.grande ? 120 : 170,
        enmarcada: enmarcada,
        proporcion: switch (escena) {
          EscenaLottie(:final composicion) =>
            composicion.bounds.width / composicion.bounds.height,
          EscenaConCodigo() => EscenaPropia.medidas.aspectRatio,
        },
      ),
      child: Container(
        // Una noche que no es la del papel, en su marco: a sangre parecería un
        // parche.
        margin: enmarcada ? _AltoEscena.margen : null,
        clipBehavior: Clip.antiAlias,
        decoration: ShapeDecoration(
          color: fondoEscena,
          // La misma esquina en las tres identidades: es la de los dibujos.
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(enmarcada ? AppRadius.xl : 0),
          ),
        ),
        child: Center(
          child: switch (escena) {
            EscenaLottie(:final composicion, :final guion) => EscenaPorPasos(
              composicion: composicion,
              guion: guion,
              paso: widget.paso,
              ritmo: ritmo,
              entero: widget.entero,
              activa: widget.activa,
              colores: colores,
              alSeguir: widget.alSeguir,
              alJugar: () => setState(() => _jugado = widget.paso),
            ),
            EscenaConCodigo(:final compartido, :final tarjeta) => EscenaPropia(
              compartido: compartido,
              tarjeta: tarjeta,
              paso: widget.paso,
              ritmo: ritmo,
              entero: widget.entero,
              activa: widget.activa,
              alSeguir: widget.alSeguir,
              alCambiarPista: (pista) => setState(() => _pistaPropia = pista),
            ),
          },
        ),
      ),
    );
  }

  /// Uno por paso; el de ahora, más largo.
  Widget _puntos(TokensContextuales t) => ExcludeSemantics(
    child: Row(
      key: const ValueKey('pasos_puntos'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < widget.tarjeta.pasos; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: AnimatedContainer(
              duration: _duracion(context, AppMovimiento.medio),
              curve: AppMovimiento.curva,
              width: i == widget.paso ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: i <= widget.paso ? widget.rama : t.inactivo,
                borderRadius: BorderRadius.circular(AppRadius.capsula),
              ),
            ),
          ),
      ],
    ),
  );

  Duration _duracion(BuildContext context, Duration normal) =>
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
      ? Duration.zero
      : normal;

  /// Todas, una encima de otra y solo la de ahora a la vista: así el dibujo no
  /// cambia de alto al pasar de una corta a una larga. Con la letra muy grande
  /// hay que bajar para leer, y entonces solo la de ahora: ni un hueco de más.
  Widget _frases(BuildContext context) => Stack(
    children: [
      for (final (i, frase) in widget.tarjeta.frases.indexed)
        if (!widget.grande || i == widget.paso)
          ExcludeSemantics(
            excluding: i != widget.paso,
            child: AnimatedOpacity(
              key: ValueKey('frase_$i'),
              opacity: i == widget.paso ? 1 : 0,
              duration: _duracion(
                context,
                i == widget.paso ? AppMovimiento.medio : AppMovimiento.corto,
              ),
              child: Semantics(
                container: true,
                liveRegion: true,
                child: SizedBox(
                  width: double.infinity,
                  child: TextoPildora(frase),
                ),
              ),
            ),
          ),
    ],
  );

  Widget _pista(BuildContext context, TokensContextuales t) {
    final juego = switch (widget.tarjeta.escena) {
      EscenaLottie(:final guion) => switch (guion.juego) {
        final juego? when juego.paso == widget.paso =>
          _jugado == widget.paso ? juego.luego : juego.dice,
        _ => '',
      },
      EscenaConCodigo() => _pistaPropia,
    };
    final tocaJuego = juego.isNotEmpty;
    final texto = tocaJuego
        ? juego
        : AppLocalizations.of(context)!.pildoraTocaParaSeguir;
    // «Toca donde quieras» no vale con TalkBack: ahí se sigue con el botón.
    return ExcludeSemantics(
      excluding: !tocaJuego,
      child: Text(
        texto,
        key: const ValueKey('pasos_pista'),
        style: LetraLectura.en(
          context,
          tocaJuego ? _ramaLegible(t) : t.textMuted,
        ).nota,
      ),
    );
  }
}

/// Todo el ancho, y el alto que le toque por su [proporcion]. Cuando se le
/// pregunta cuánto necesita, dice [minimo]: con menos, cede.
class _AltoEscena extends SingleChildLayoutDelegate {
  const _AltoEscena({
    required this.minimo,
    required this.proporcion,
    required this.enmarcada,
  });

  /// El del marco.
  static const margen = EdgeInsets.symmetric(horizontal: AppSpacing.ms);

  final double minimo;
  final double proporcion;
  final bool enmarcada;

  @override
  Size getSize(BoxConstraints constraints) {
    final ancho = constraints.hasBoundedWidth ? constraints.maxWidth : 0.0;
    if (!constraints.hasBoundedHeight) return Size(ancho, minimo);
    final suyo = (ancho - (enmarcada ? margen.horizontal : 0)) / proporcion;
    return Size(ancho, math.min(suyo, constraints.maxHeight));
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(getSize(constraints));

  @override
  bool shouldRelayout(_AltoEscena anterior) =>
      anterior.minimo != minimo ||
      anterior.proporcion != proporcion ||
      anterior.enmarcada != enmarcada;
}
