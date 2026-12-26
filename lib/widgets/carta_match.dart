import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/match.dart';
import '../theme/color_rama.dart';
import 'dibujo_portada.dart';

/// Lo que se puede hacer con una carta de Match.
enum DecisionMatch { leer, luego, no }

/// Desplazamiento a partir del cual soltar cuenta como decisión. Por debajo, la
/// carta vuelve al centro.
const double _umbral = 100;

/// Inclinación máxima al arrastrar, en radianes (~2,3°).
const double _inclinacionMaxima = 0.04;

const Duration _duracionVuelta = Duration(milliseconds: 250);
const Duration _duracionSalida = Duration(milliseconds: 220);

/// Una píldora de Match con sus tres botones. A la derecha se lee y a la
/// izquierda no; «Luego» sale hacia arriba y no tiene gesto.
///
/// Solo presentación: no sabe nada de red ni de qué viene después. Los gestos y
/// los botones acaban en [_lanzar], que saca la carta y entonces avisa: decide
/// una sola vez.
class CartaMatch extends StatefulWidget {
  const CartaMatch({super.key, required this.tarjeta, required this.alDecidir});

  final TarjetaMatch tarjeta;
  final ValueChanged<DecisionMatch> alDecidir;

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
    setState(() => _lugar += Offset(detalles.delta.dx, 0));
  }

  void _alSoltar(DragEndDetails _) {
    if (_decidida) return;
    if (_lugar.dx.abs() >= _umbral) {
      _lanzar(_lugar.dx > 0 ? DecisionMatch.leer : DecisionMatch.no);
    } else {
      _animarHasta(Offset.zero, _duracionVuelta);
    }
  }

  void _lanzar(DecisionMatch decision) {
    if (_decidida) return;
    setState(() => _decidida = true);
    unawaited(HapticFeedback.lightImpact());
    final pantalla = MediaQuery.sizeOf(context);
    // Con «quitar animaciones» se va de golpe, pero el aviso llega.
    final quieta = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _animarHasta(
      switch (decision) {
        DecisionMatch.leer => Offset(pantalla.width * 1.5, 0),
        DecisionMatch.no => Offset(-pantalla.width * 1.5, 0),
        DecisionMatch.luego => Offset(0, -pantalla.height),
      },
      quieta ? Duration.zero : _duracionSalida,
      alTerminar: () => widget.alDecidir(decision),
    );
  }

  @override
  Widget build(BuildContext context) {
    // -1, un «No» del todo; 1, a leer del todo.
    final intencion = (_lugar.dx / _umbral).clamp(-1.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: GestureDetector(
            onHorizontalDragUpdate: _alArrastrar,
            onHorizontalDragEnd: _alSoltar,
            child: Transform.translate(
              offset: _lugar,
              child: Transform.rotate(
                angle: intencion * _inclinacionMaxima,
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
        ),
        const SizedBox(height: AppSpacing.md),
        _botones(context),
      ],
    );
  }

  /// Insinúa hacia dónde va mientras se arrastra.
  Widget _sello(BuildContext context, double intencion) {
    final leer = intencion > 0;
    final color = leer
        ? tokens(context).success
        : Theme.of(context).colorScheme.error;
    return Positioned(
      top: AppSpacing.lg,
      left: leer ? AppSpacing.lg : null,
      right: leer ? null : AppSpacing.lg,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: intencion.abs(),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.92),
              border: Border.all(color: Colors.white70),
            ),
            child: Icon(
              leer ? LucideIcons.bookOpen : LucideIcons.x,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }

  /// En una fila si caben; con poco ancho o letra grande, «Leer» encima.
  Widget _botones(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    VoidCallback? al(DecisionMatch d) => _decidida ? null : () => _lanzar(d);
    final no = Expanded(
      child: OutlinedButton(
        key: const ValueKey('match_no'),
        onPressed: al(DecisionMatch.no),
        child: Text(l.matchNo),
      ),
    );
    final luego = Expanded(
      child: OutlinedButton(
        key: const ValueKey('match_luego'),
        onPressed: al(DecisionMatch.luego),
        child: Text(l.matchLuego),
      ),
    );
    final leer = ElevatedButton(
      key: const ValueKey('match_leer'),
      onPressed: al(DecisionMatch.leer),
      child: Text(l.matchLeer),
    );
    const hueco = SizedBox(width: AppSpacing.sm);
    final enFila =
        MediaQuery.sizeOf(context).width >= 340 &&
        MediaQuery.textScalerOf(context).scale(1) <= 1.2;
    if (enFila) {
      return Row(
        children: [
          no,
          hueco,
          luego,
          hueco,
          Expanded(child: leer),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        leer,
        const SizedBox(height: AppSpacing.sm),
        Row(children: [no, hueco, luego]),
      ],
    );
  }
}

/// La portada en grande, sobre el color de su tema: el dibujo, su subtema con
/// la cuenta, el gancho y el libro.
class _Cartel extends StatelessWidget {
  const _Cartel({required this.tarjeta});

  final TarjetaMatch tarjeta;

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
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (conDibujo)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: DibujoPortada(
                      svg: tarjeta.portadaSvg,
                      rama: color,
                      codigoRama: tarjeta.pildora.rama?.codigo,
                      alto: caja.maxHeight * 0.45,
                    ),
                  ),
                Expanded(
                  // Lo que no quepa se desliza: no se corta.
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: _texto(context, sobreRama(color)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _texto(BuildContext context, Color tinta) {
    final l = AppLocalizations.of(context)!;
    final letra = Theme.of(context).textTheme;
    final p = tarjeta.pildora;
    final s = tarjeta.subtema;
    final libro = [?tarjeta.libro, ?tarjeta.autor].join(' · ');
    return Semantics(
      container: true,
      // Al salir otra, TalkBack la lee.
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
