import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/json.dart';
import '../models/match.dart';
import '../theme/color_rama.dart';
import '../theme/letra_lectura.dart';
import 'dibujo_portada.dart';

/// Lo que se puede hacer con una carta de Match: el corazón o la ✕.
enum DecisionMatch { si, no }

/// Desplazamiento a partir del cual soltar cuenta como decisión. Por debajo, la
/// carta vuelve al centro.
const double _umbral = 100;

/// Con menos arrastre también decide si se suelta con este impulso (píxeles por
/// segundo): un tirón corto y rápido.
const double _impulso = 700;

/// Inclinación con la carta a un ancho de pantalla, en radianes (~17°).
const double _inclinacion = 0.3;

const Duration _duracionVuelta = Duration(milliseconds: 250);
const Duration _duracionSalida = Duration(milliseconds: 280);

/// Una píldora de Match, con su corazón y su ✕. Se arrastra con el dedo: a la
/// derecha es un corazón y a la izquierda, una ✕. Al moverla asoma la siguiente.
///
/// Solo presentación: no sabe nada de red ni de qué viene después. Los gestos y
/// los botones acaban en [_lanzar], que saca la carta y entonces avisa: decide
/// una sola vez.
class CartaMatch extends StatefulWidget {
  const CartaMatch({
    super.key,
    required this.tarjeta,
    required this.alDecidir,
    this.siguiente,
    this.alDeshacer,
  });

  final TarjetaMatch tarjeta;

  /// La que se ve debajo al apartar esta.
  final TarjetaMatch? siguiente;
  final ValueChanged<DecisionMatch> alDecidir;

  /// Volver a la anterior. Sin nada que deshacer, no hay botón.
  final VoidCallback? alDeshacer;

  @override
  State<CartaMatch> createState() => _CartaMatchState();
}

class _CartaMatchState extends State<CartaMatch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controlador;

  /// Cuánto se ha movido desde el centro. Lo escriben el dedo y la animación.
  Offset _lugar = Offset.zero;
  Offset _desde = Offset.zero;
  Offset _hasta = Offset.zero;
  bool _decidida = false;

  /// Cogida por abajo gira al revés, como una carta de verdad.
  double _giro = 1;

  @override
  void initState() {
    super.initState();
    _controlador = AnimationController(vsync: this)
      ..addListener(() {
        final avance = Curves.easeOut.transform(_controlador.value);
        setState(() => _lugar = Offset.lerp(_desde, _hasta, avance)!);
      });
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _animarHasta(
    Offset destino,
    Duration duracion, {
    VoidCallback? alTerminar,
  }) {
    _desde = _lugar;
    _hasta = destino;
    _controlador
      ..duration = duracion
      ..reset();
    _controlador.forward().whenComplete(() {
      if (mounted) alTerminar?.call();
    });
  }

  void _alArrastrar(DragUpdateDetails detalles) {
    if (_decidida) return;
    // Si venía volviendo al centro y el dedo la agarra, manda el dedo.
    _controlador.stop();
    setState(() => _lugar += detalles.delta);
  }

  void _alSoltar([DragEndDetails? detalles]) {
    if (_decidida) return;
    final dx = _lugar.dx;
    final impulso = detalles?.velocity.pixelsPerSecond.dx ?? 0;
    final tiron = impulso.abs() >= _impulso && impulso.sign == dx.sign;
    if (dx.abs() >= _umbral || tiron) {
      _lanzar(dx > 0 ? DecisionMatch.si : DecisionMatch.no);
    } else if (_lugar != Offset.zero) {
      _animarHasta(Offset.zero, _duracionVuelta);
    }
  }

  void _lanzar(DecisionMatch decision) {
    if (_decidida) return;
    setState(() => _decidida = true);
    unawaited(HapticFeedback.lightImpact());
    final ancho = MediaQuery.sizeOf(context).width * 1.5;
    // Con «quitar animaciones» se va de golpe, pero el aviso llega.
    final quieta = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _animarHasta(
      Offset(decision == DecisionMatch.si ? ancho : -ancho, _lugar.dy),
      quieta ? Duration.zero : _duracionSalida,
      alTerminar: () => widget.alDecidir(decision),
    );
  }

  @override
  Widget build(BuildContext context) {
    // -1, una ✕ del todo; 1, un corazón del todo.
    final intencion = (_lugar.dx / _umbral).clamp(-1.0, 1.0);
    final siguiente = _lugar == Offset.zero ? null : widget.siguiente;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, caja) => Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                if (siguiente != null)
                  ExcludeSemantics(
                    child: Transform.scale(
                      scale: 0.94 + 0.06 * intencion.abs(),
                      child: _Cartel(tarjeta: siguiente),
                    ),
                  ),
                GestureDetector(
                  // TalkBack decide con los botones, no desplazando.
                  excludeFromSemantics: true,
                  // Desde donde se puso el dedo: la carta no se le escapa.
                  dragStartBehavior: DragStartBehavior.down,
                  onPanDown: (d) => _giro =
                      d.localPosition.dy > caja.maxHeight * 0.6 ? -1 : 1,
                  onPanUpdate: _alArrastrar,
                  onPanEnd: _alSoltar,
                  onPanCancel: _alSoltar,
                  child: Transform.translate(
                    offset: _lugar,
                    child: Transform.rotate(
                      angle:
                          (_lugar.dx / caja.maxWidth).clamp(-1.0, 1.0) *
                          _inclinacion *
                          _giro,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _Cartel(tarjeta: widget.tarjeta),
                          if (intencion != 0) _sello(context, intencion),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _botones(context, intencion),
      ],
    );
  }

  /// Dice lo que va a pasar mientras se arrastra, como un sello de tinta.
  Widget _sello(BuildContext context, double intencion) {
    final l = AppLocalizations.of(context)!;
    final si = intencion > 0;
    final color = tintaMatch(si: si, fondo: Colors.white);
    return Positioned(
      top: AppSpacing.xl,
      left: si ? AppSpacing.lg : null,
      right: si ? null : AppSpacing.lg,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: intencion.abs(),
          child: Transform.rotate(
            angle: si ? -0.26 : 0.26,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: color, width: 4),
              ),
              child: Text(
                si ? l.matchSelloSi : l.matchSelloNo,
                // Es un dibujo: no crece con la letra del móvil.
                textScaler: TextScaler.noScaling,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// La ✕ y el corazón. A la izquierda, más pequeño, volver a la anterior; a la
  /// derecha, su mismo hueco, para que los dos queden en el centro.
  Widget _botones(BuildContext context, double intencion) {
    final l = AppLocalizations.of(context)!;
    VoidCallback? al(DecisionMatch d) => _decidida ? null : () => _lanzar(d);
    // En un móvil estrecho, los huecos ceden.
    const hueco = Flexible(child: SizedBox(width: AppSpacing.lg));
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox.square(
          dimension: 48,
          child: widget.alDeshacer == null
              ? null
              : IconButton(
                  key: const ValueKey('match_deshacer'),
                  tooltip: l.matchDeshacer,
                  onPressed: _decidida ? null : widget.alDeshacer,
                  icon: const Icon(LucideIcons.undo2, size: 24),
                  color: tokens(context).textMuted,
                ),
        ),
        hueco,
        _BotonRedondo(
          key: const ValueKey('match_no'),
          nombre: l.matchNo,
          icono: Icons.close_rounded,
          si: false,
          fuerza: math.max(0, -intencion),
          alPulsar: al(DecisionMatch.no),
        ),
        hueco,
        _BotonRedondo(
          key: const ValueKey('match_si'),
          nombre: l.matchSi,
          icono: Icons.favorite_rounded,
          si: true,
          fuerza: math.max(0, intencion),
          alPulsar: al(DecisionMatch.si),
        ),
        hueco,
        const SizedBox.square(dimension: 48),
      ],
    );
  }
}

/// El verde del corazón y el rojo de la ✕ son los mismos en todas las identidades:
/// en la muestra de la tienda, también.
const Color verdeMatch = AppColors.verdeEsmeralda;
const Color rojoMatch = Color(0xFFF0484F);

/// El de cada uno, legible sobre [fondo].
Color tintaMatch({required bool si, required Color fondo}) =>
    ajustarContraste(si ? verdeMatch : rojoMatch, [fondo], minimo: 3);

/// Uno de los dos botones grandes. Sus iconos son los de Material: Lucide no tiene
/// un corazón relleno. Se llena de su color según [fuerza] (de 0 a
/// 1), lo que lleve arrastrada la carta hacia él.
class _BotonRedondo extends StatelessWidget {
  const _BotonRedondo({
    super.key,
    required this.nombre,
    required this.icono,
    required this.si,
    required this.fuerza,
    required this.alPulsar,
  });

  static const double lado = 72;

  final String nombre;
  final IconData icono;
  final bool si;
  final double fuerza;
  final VoidCallback? alPulsar;

  @override
  Widget build(BuildContext context) {
    final fondo = tokens(context).surface;
    final color = tintaMatch(si: si, fondo: fondo);
    return Transform.scale(
      scale: 1 + 0.12 * fuerza,
      child: SizedBox.square(
        dimension: lado,
        child: IconButton(
          tooltip: nombre,
          onPressed: alPulsar,
          style: IconButton.styleFrom(
            shape: CircleBorder(side: BorderSide(color: color, width: 2)),
            backgroundColor: Color.lerp(fondo, color, fuerza),
            disabledBackgroundColor: Color.lerp(fondo, color, fuerza),
          ),
          icon: Icon(
            icono,
            size: 38,
            color: Color.lerp(color, sobreRama(color), fuerza),
          ),
        ),
      ),
    );
  }
}

/// La portada en grande, sobre el color de su tema: el dibujo, el nombre del
/// tema en la esquina, su subtema con la cuenta, el gancho y el libro.
class _Cartel extends StatelessWidget {
  const _Cartel({required this.tarjeta});

  final TarjetaMatch tarjeta;

  /// El nombre de su tema. Sin él, no sale nada.
  String? get _categoria => textoSinBlancos(tarjeta.pildora.rama?.nombre);

  @override
  Widget build(BuildContext context) {
    final id = identidad(context);
    final color = colorDeRama(context, tarjeta.pildora.rama?.color);
    final forma = formaIdentidad(id, radio: id.radioHero);
    return DecoratedBox(
      decoration: ShapeDecoration(color: color, shape: forma),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: forma),
        child: LayoutBuilder(
          builder: (context, caja) {
            // Con poco alto o la letra grande, el sitio es del texto.
            final conDibujo =
                caja.maxHeight >= 380 &&
                MediaQuery.textScalerOf(context).scale(1) <= 1.5;
            if (!conDibujo) return _letra(context, color, conDibujo: false);
            final categoria = _categoria;
            final cartel = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // El dibujo, todo lo que deje el texto, que va abajo.
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: LayoutBuilder(
                      builder: (context, hueco) => Center(
                        child: DibujoPortada(
                          svg: tarjeta.portadaSvg,
                          rama: color,
                          codigoRama: tarjeta.pildora.rama?.codigo,
                          alto: math.min(
                            hueco.maxHeight,
                            hueco.maxWidth * 0.86,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight:
                        caja.maxHeight *
                        (MediaQuery.textScalerOf(context).scale(1) > 1.3
                            ? 0.68
                            : 0.55),
                  ),
                  child: _letra(context, color, conDibujo: true),
                ),
              ],
            );
            if (categoria == null) return cartel;
            // Encima y no en la columna: no le quita sitio a nada.
            return Stack(
              fit: StackFit.expand,
              children: [
                cartel,
                Positioned(
                  top: AppSpacing.sm,
                  left: AppSpacing.sm,
                  right: AppSpacing.sm,
                  child: Align(
                    alignment: Alignment.topRight,
                    child: _EtiquetaCategoria(nombre: categoria, rama: color),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Lo que no quepa se desliza: no se corta.
  Widget _letra(BuildContext context, Color color, {required bool conDibujo}) =>
      SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: _texto(context, sobreRama(color), conDibujo: conDibujo),
      );

  Widget _texto(BuildContext context, Color tinta, {required bool conDibujo}) {
    final l = AppLocalizations.of(context)!;
    final letra = Theme.of(context).textTheme;
    final p = tarjeta.pildora;
    final s = tarjeta.subtema;
    final libro = [?tarjeta.libro, ?tarjeta.autor].join(' · ');
    final categoria = _categoria;
    return Semantics(
      container: true,
      // Al salir otra, TalkBack la lee.
      liveRegion: true,
      // Se lee aquí, con lo demás; la escrita, en la esquina o en su línea, no.
      label: categoria,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sin dibujo, una etiqueta en la esquina taparía el texto.
          if (!conDibujo && categoria != null) ...[
            ExcludeSemantics(
              child: Text(
                categoria,
                style: letra.labelMedium?.copyWith(color: tinta),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          Text(
            [
              if (s != null) l.subtemaCuenta(s.titulo, s.leidas, s.total),
              l.pildoraMinutos(p.minutos),
            ].join(' · '),
            style: estiloDato(context)?.copyWith(color: tinta),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            p.gancho.isEmpty ? p.titulo : p.gancho,
            textScaler: escalaTitular(context),
            style: letra.headlineMedium?.copyWith(color: tinta),
          ),
          if (libro.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.ms),
            Text(libro, style: letra.bodyMedium?.copyWith(color: tinta)),
          ],
        ],
      ),
    );
  }
}

/// El nombre del tema, en la esquina de la carta. En el tono del disco, para que
/// sean del mismo dibujo.
class _EtiquetaCategoria extends StatelessWidget {
  const _EtiquetaCategoria({required this.nombre, required this.rama});

  final String nombre;
  final Color rama;

  @override
  Widget build(BuildContext context) {
    final fondo = discoDeRama(rama);
    return ExcludeSemantics(
      child: DecoratedBox(
        key: const ValueKey('match_categoria'),
        decoration: ShapeDecoration(
          color: fondo,
          shape: formaIdentidad(identidad(context), radio: AppRadius.capsula),
          // Un filo del color de la carta: con letra grande roza el disco, que es
          // del mismo tono, y sin él serían una sola mancha.
          shadows: [BoxShadow(color: rama, spreadRadius: 2)],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs / 2,
          ),
          child: Text(
            nombre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            // Con tope, como el gancho: más grande taparía el dibujo.
            textScaler: escalaTitular(context),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: sobreRama(fondo),
              // Junta: «Cuerpo y salud» cabe a 360 sin pisar el disco.
              letterSpacing: 0,
            ),
          ),
        ),
      ),
    );
  }
}
