import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../services/reproductor_audio.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/papel.dart';
import 'caja_papel.dart';

/// El audio de la píldora: suena al aparecer, se pausa al salir de la app y
/// calla al desaparecer. El reproductor es suyo: lo crea y lo cierra.
class BarraEscuchar extends StatefulWidget {
  const BarraEscuchar({
    super.key,
    required this.url,
    this.segundos,
    required this.alTerminar,
    required this.alCerrar,
  });

  final String url;

  /// Lo que dura según el backend, hasta que lo diga el propio audio.
  final int? segundos;

  /// Ha sonado hasta el final.
  final VoidCallback alTerminar;
  final VoidCallback alCerrar;

  static const List<double> velocidades = [1, 1.25, 1.5, 2];

  @override
  State<BarraEscuchar> createState() => _BarraEscucharState();
}

class _BarraEscucharState extends State<BarraEscuchar> {
  ReproductorAudio? _reproductor;
  StreamSubscription<void>? _terminados;
  AppLifecycleListener? _vida;

  /// Por dónde va el dedo mientras arrastra la barra, en milisegundos.
  double? _arrastre;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reproductor != null) return;
    final r = _reproductor = AmbitoConocimiento.de(context).nuevoReproductor();
    _terminados = r.terminados.listen((_) => widget.alTerminar());
    _vida = AppLifecycleListener(onPause: () => unawaited(r.pausar()));
    unawaited(r.reproducir(widget.url));
  }

  @override
  void dispose() {
    unawaited(_terminados?.cancel());
    _vida?.dispose();
    unawaited(_reproductor?.cerrar());
    super.dispose();
  }

  static String _reloj(double ms) {
    final s = ms ~/ 1000;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  static String _textoVelocidad(double v) =>
      v == v.roundToDouble() ? '${v.toInt()}' : '$v'.replaceAll('.', ',');

  void _siguienteVelocidad(double actual) {
    const v = BarraEscuchar.velocidades;
    unawaited(
      _reproductor!.cambiarVelocidad(v[(v.indexOf(actual) + 1) % v.length]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tintas(context);
    final texto = Theme.of(context).textTheme;
    return ValueListenableBuilder<EstadoReproductor>(
      valueListenable: _reproductor!.estado,
      builder: (context, e, _) {
        final total = math.max(
          0.0,
          e.duracion > Duration.zero
              ? e.duracion.inMilliseconds.toDouble()
              : (widget.segundos ?? 0) * 1000.0,
        );
        final ahora = (_arrastre ?? e.posicion.inMilliseconds.toDouble()).clamp(
          0.0,
          total,
        );
        final velocidad = _textoVelocidad(e.velocidad);
        return CajaPapel(
          relleno: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    key: const ValueKey('escuchar_reproducir'),
                    tooltip: e.sonando ? l.escucharPausar : l.escucharSeguir,
                    onPressed: e.cargando
                        ? null
                        : () => unawaited(
                            e.sonando
                                ? _reproductor!.pausar()
                                : _reproductor!.reproducir(widget.url),
                          ),
                    icon: e.cargando
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            e.sonando ? LucideIcons.pause : LucideIcons.play,
                            color: t.primaryTrazo,
                          ),
                  ),
                  Expanded(
                    child: Slider(
                      key: const ValueKey('escuchar_barra'),
                      max: total > 0 ? total : 1,
                      value: ahora,
                      semanticFormatterCallback: _reloj,
                      onChanged: total > 0 && !e.cargando && !e.fallo
                          ? (v) => setState(() => _arrastre = v)
                          : null,
                      onChangeEnd: (v) {
                        setState(() => _arrastre = null);
                        unawaited(
                          _reproductor!.saltarA(
                            Duration(milliseconds: v.round()),
                          ),
                        );
                      },
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('escuchar_cerrar'),
                    tooltip: l.escucharCerrar,
                    onPressed: widget.alCerrar,
                    icon: Icon(LucideIcons.x, color: t.textMuted),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        e.fallo
                            ? l.escucharFallo
                            : '${_reloj(ahora)} / ${_reloj(total)}',
                        style: texto.bodySmall?.copyWith(color: t.textMuted),
                      ),
                    ),
                    Semantics(
                      label: l.escucharVelocidad(velocidad),
                      button: true,
                      excludeSemantics: true,
                      child: TextButton(
                        key: const ValueKey('escuchar_velocidad'),
                        onPressed: () => _siguienteVelocidad(e.velocidad),
                        child: Text('$velocidad×'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
