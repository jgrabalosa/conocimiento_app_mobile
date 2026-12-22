import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/categoria_conocimiento.dart';
import '../models/ruta.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/cartel_ruta.dart';
import '../widgets/error_carga.dart';
import '../widgets/fila_rama.dart';
import 'match_screen.dart';
import 'ruta_screen.dart';

/// Explorar: el cuerpo de la pestaña (el shell pone el fondo y la barra).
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
    final porRama = <int, List<RutaResumen>>{};
    for (final r in _rutas) {
      final id = r.ramaId;
      if (id != null) porRama.putIfAbsent(id, () => []).add(r);
    }
    final hayRutas = ramas.any((r) => porRama.containsKey(r.categoriaId));
    final botonMatch = Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        key: const ValueKey('explorar_match'),
        onPressed: () => unawaited(abrirMatch(context)),
        icon: const Icon(LucideIcons.layers, size: 18),
        label: Text(l.matchTitulo),
      ),
    );
    if (!hayRutas) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              0,
            ),
            child: botonMatch,
          ),
          Expanded(
            child: EstadoVacio(
              titulo: l.explorarVacioTitulo,
              texto: l.explorarVacioTexto,
            ),
          ),
        ],
      );
    }
    final texto = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                botonMatch,
                const SizedBox(height: AppSpacing.sm),
                Text(l.explorarAyuda, style: texto.bodyMedium),
                for (final rama in ramas) ...[
                  _CabeceraRama(rama: rama),
                  if (porRama[rama.categoriaId] == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        l.explorarRamaVacia,
                        style: texto.bodyMedium?.copyWith(
                          color: tokens(context).textMuted,
                        ),
                      ),
                    )
                  else
                    for (final ruta in porRama[rama.categoriaId]!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: CartelRuta(
                          key: ValueKey('ruta_${ruta.id}'),
                          ruta: ruta,
                          colorRama: rama.color,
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

class _CabeceraRama extends StatelessWidget {
  const _CabeceraRama({required this.rama});

  final CategoriaConocimiento rama;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final t = tokens(context);
    final descripcion = rama.descripcion;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          iconoDeCategoria(rama.icono, colorDeCategoria(rama.color, t)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(rama.nombre, style: texto.titleLarge),
                ),
                if (descripcion != null && descripcion.isNotEmpty)
                  Text(
                    descripcion,
                    style: texto.bodySmall?.copyWith(color: t.textMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
