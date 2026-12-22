import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/categoria_conocimiento.dart';
import '../models/ruta.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/color_rama.dart';
import '../theme/icono_rama.dart';
import '../widgets/cartel_ruta.dart';
import '../widgets/error_carga.dart';
import 'match_screen.dart';
import 'ruta_screen.dart';

/// Explorar: el cuerpo de la pestaña (el shell pone el fondo y la barra).
/// Arriba, «Elegir al vuelo» para quien no sabe qué leer; debajo, las rutas.
class ExplorarScreen extends StatefulWidget {
  const ExplorarScreen({super.key, required this.activa});

  /// Si es la pestaña que se ve.
  final bool activa;

  @override
  State<ExplorarScreen> createState() => _ExplorarScreenState();
}

class _ExplorarScreenState extends State<ExplorarScreen> {
  ServiciosConocimiento? _servicios;
  List<CategoriaConocimiento>? _ramas;
  List<RutaResumen> _rutas = const [];
  Object? _error;

  /// Cuenta las peticiones: solo la última pedida pinta lo que llega.
  int _vuelta = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    s.cambios.addListener(_alCambiar);
    unawaited(_pedir());
  }

  @override
  void didUpdateWidget(ExplorarScreen viejo) {
    super.didUpdateWidget(viejo);
    if (!viejo.activa && widget.activa) unawaited(_pedir());
  }

  @override
  void dispose() {
    _servicios?.cambios.removeListener(_alCambiar);
    super.dispose();
  }

  void _alCambiar() {
    if (widget.activa) unawaited(_pedir());
  }

  Future<void> _pedir() async {
    final vuelta = ++_vuelta;
    try {
      final api = _servicios!.api;
      final (ramas, rutas) = await (api.categorias(), api.rutas()).wait;
      if (!mounted || vuelta != _vuelta) return;
      setState(() {
        _ramas = [...ramas]..sort((a, b) => a.orden.compareTo(b.orden));
        _rutas = rutas;
        _error = null;
      });
    } catch (e) {
      if (!mounted || vuelta != _vuelta) return;
      if (_ramas == null) setState(() => _error = e);
    }
  }

  void _reintentar() {
    setState(() => _error = null);
    unawaited(_pedir());
  }

  @override
  Widget build(BuildContext context) {
    final ramas = _ramas;
    if (ramas == null) {
      final error = _error;
      if (error == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return ErrorCarga(error: error, onReintentar: _reintentar);
    }
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final t = tokens(context);
    // Por el orden de su rama y, dentro, como vienen. Una rama desconocida no
    // sale. (Un bucle por rama: `sort` no es estable.)
    final seguidas = <(CategoriaConocimiento, RutaResumen)>[
      for (final rama in ramas)
        for (final ruta in _rutas)
          if (ruta.ramaId == rama.categoriaId) (rama, ruta),
    ];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(l.navExplorar, style: texto.headlineLarge),
                ),
                const SizedBox(height: AppSpacing.md),
                _TarjetaVuelo(ramas: ramas),
                if (seguidas.isEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Semantics(
                    header: true,
                    child: Text(
                      l.explorarVacioTitulo,
                      textAlign: TextAlign.center,
                      style: texto.titleLarge,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l.explorarVacioTexto,
                    textAlign: TextAlign.center,
                    style: texto.bodyMedium?.copyWith(color: t.textMuted),
                  ),
                ] else ...[
                  const SizedBox(height: AppSpacing.lg),
                  Semantics(
                    header: true,
                    child: Text(l.explorarRutas, style: texto.headlineSmall),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final (rama, ruta) in seguidas)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.ms),
                      child: CartelRuta(
                        key: ValueKey('ruta_${ruta.id}'),
                        ruta: ruta,
                        colorRama: rama.color,
                        codigoRama: rama.codigo,
                        nombreRama: rama.nombre,
                        alTocar: () => unawaited(abrirRuta(context, ruta.id)),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// «¿No sabes qué leer?»: lleva a Match.
class _TarjetaVuelo extends StatelessWidget {
  const _TarjetaVuelo({required this.ramas});

  final List<CategoriaConocimiento> ramas;

  /// Por debajo de este ancho, o con la letra grande, el abanico se esconde.
  static const double _anchoConAbanico = 300;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final grande = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    return SuperficieIdentidad(
      protagonista: true,
      child: LayoutBuilder(
        builder: (context, caja) {
          final conAbanico =
              !grande && caja.maxWidth >= _anchoConAbanico && ramas.isNotEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (conAbanico) ...[
                    _Abanico(ramas: ramas),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            l.explorarVueloTitulo,
                            style: texto.titleLarge,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(l.explorarVueloTexto, style: texto.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ElevatedButton.icon(
                  key: const ValueKey('explorar_match'),
                  onPressed: () => unawaited(abrirMatch(context)),
                  icon: const Icon(LucideIcons.shuffle, size: 18),
                  label: Text(l.matchTitulo),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Tres portadas pequeñas en abanico, con el color de las tres primeras ramas.
/// Solo adorno: fuera de la semántica.
class _Abanico extends StatelessWidget {
  const _Abanico({required this.ramas});

  final List<CategoriaConocimiento> ramas;

  static const double _ancho = 56;
  static const double _alto = 76;

  @override
  Widget build(BuildContext context) {
    final primeras = ramas.take(3).toList();
    // De atrás adelante: la primera rama, la de delante.
    const giros = [0.0, 0.22, -0.22];
    const corrimientos = [0.0, 26.0, -26.0];
    return ExcludeSemantics(
      child: SizedBox(
        width: _ancho + 2 * 26 + AppSpacing.sm,
        height: _alto + AppSpacing.md,
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (var i = primeras.length - 1; i >= 0; i--)
              Transform.translate(
                offset: Offset(corrimientos[i], 0),
                child: Transform.rotate(
                  angle: giros[i],
                  child: _Portada(rama: primeras[i], delante: i == 0),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Portada extends StatelessWidget {
  const _Portada({required this.rama, required this.delante});

  final CategoriaConocimiento rama;
  final bool delante;

  @override
  Widget build(BuildContext context) {
    final color = colorDeRama(context, rama.color);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSpacing.sm),
      ),
      child: SizedBox(
        width: _Abanico._ancho,
        height: _Abanico._alto,
        child: delante
            ? Icon(iconoDeRama(rama.codigo), size: 28, color: sobreRama(color))
            : null,
      ),
    );
  }
}
