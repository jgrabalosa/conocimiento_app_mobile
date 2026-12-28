import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../theme/letra_lectura.dart';
import '../theme/papel.dart';

/// Un contenido con su scroll, a lo ancho de una columna de lectura, que **avisa
/// si hay más debajo**: cuando no cabe, el texto se funde con el papel en los
/// últimos [alturaFundido] y, donde ya no queda texto a la vista, un botón
/// redondo («Seguir leyendo») baja lo que se lee menos un renglón. El botón
/// no tapa ninguna palabra. Desaparece al llegar abajo y no sale si todo cabe.
///
/// Se vuelve a mirar solo cuando cambia la ventana, la letra o el contenido
/// (el dibujo tarda): lo avisa el propio scroll.
class ConMas extends StatefulWidget {
  const ConMas({
    super.key,
    required this.hijo,
    this.arriba = false,
    this.llena = false,
  });

  /// El contenido, con el alto que hay a la vista. Si cabe, va en medio (o
  /// arriba, con [arriba]).
  final Widget Function(double alto) hijo;
  final bool arriba;

  /// El contenido va de borde a borde y ocupa al menos todo el alto: lo que
  /// lleve un `Expanded` se queda con lo que sobre. Los márgenes los pone él.
  final bool llena;

  /// Lo que se funde con el papel por abajo.
  static const double alturaFundido = 80;

  /// Desde qué parte del fundido ya es todo papel: ahí va el botón.
  static const double inicioLiso = 0.4;

  /// El aire de debajo del contenido.
  static const double respiro = AppSpacing.md;

  /// El botón.
  static const double lado = 48;

  /// Cuántos renglones de los que se leían siguen a la vista al bajar.
  static const int renglonesQueSeQuedan = 1;

  /// La clave del botón.
  static const Key claveBoton = ValueKey('pildora_hay_mas');

  @override
  State<ConMas> createState() => _ConMasState();
}

class _ConMasState extends State<ConMas> {
  final ScrollController _scroll = ScrollController();
  bool _hayMas = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool _alAvisar(Notification n) {
    final m = switch (n) {
      ScrollMetricsNotification() => n.metrics,
      ScrollNotification() => n.metrics,
      _ => null,
    };
    if (m != null && m.axis == Axis.vertical) {
      // Lo que queda por debajo del último renglón (o del botón) es solo aire.
      final hay = m.extentAfter > ConMas.respiro + 1;
      if (hay != _hayMas) setState(() => _hayMas = hay);
    }
    return false;
  }

  void _bajar(BuildContext context) {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    // Un renglón: lo que mide el cuerpo con la letra del sistema.
    final cuerpo = LetraLectura.en(context, Colors.transparent).cuerpo;
    final renglon =
        MediaQuery.textScalerOf(context).scale(cuerpo.fontSize!) *
        cuerpo.height!;
    final destino = math.min(
      p.maxScrollExtent,
      p.pixels +
          math.max(
            renglon,
            p.viewportDimension -
                ConMas.alturaFundido -
                renglon * ConMas.renglonesQueSeQuedan,
          ),
    );
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _scroll.jumpTo(destino);
    } else {
      _scroll.animateTo(
        destino,
        duration: AppMovimiento.medio,
        curve: AppMovimiento.curva,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = tintas(context);
    return LayoutBuilder(
      builder: (context, hueco) => Stack(
        children: [
          NotificationListener<Notification>(
            onNotification: _alAvisar,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(
                widget.llena ? 0 : AppSpacing.lg,
                AppSpacing.sm,
                widget.llena ? 0 : AppSpacing.lg,
                // Al llegar abajo el fundido se va: basta con un respiro.
                ConMas.respiro,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(
                    0,
                    hueco.maxHeight - AppSpacing.sm - ConMas.respiro,
                  ),
                ),
                child: widget.llena
                    ? IntrinsicHeight(child: widget.hijo(hueco.maxHeight))
                    : Align(
                        alignment: widget.arriba
                            ? Alignment.topCenter
                            : Alignment.center,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: LetraLectura.anchoColumna,
                          ),
                          child: widget.hijo(hueco.maxHeight),
                        ),
                      ),
              ),
            ),
          ),
          if (_hayMas) ...[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: ConMas.alturaFundido,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [t.bg.withValues(alpha: 0), t.bg],
                      stops: const [0, ConMas.inicioLiso],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Center(child: _boton(context, t)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _boton(BuildContext context, TokensContextuales t) {
    final etiqueta = AppLocalizations.of(context)!.lecturaHayMas;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: t.surface2,
        shape: CircleBorder(side: BorderSide(color: t.aroVacio)),
      ),
      child: IconButton(
        key: ConMas.claveBoton,
        tooltip: etiqueta,
        onPressed: () => _bajar(context),
        color: t.text,
        constraints: const BoxConstraints.tightFor(
          width: ConMas.lado,
          height: ConMas.lado,
        ),
        icon: const Icon(LucideIcons.chevronDown),
      ),
    );
  }
}
