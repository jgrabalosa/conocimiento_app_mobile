import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/categoria_conocimiento.dart';
import '../models/ruta.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/error_carga.dart';
import '../widgets/tarjeta_categoria.dart';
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
    if (!hayRutas) {
      return EstadoVacio(
        titulo: l.explorarVacioTitulo,
        texto: l.explorarVacioTexto,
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
                      _TarjetaRuta(ruta: ruta),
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

class _TarjetaRuta extends StatelessWidget {
  const _TarjetaRuta({required this.ruta});

  final RutaResumen ruta;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final t = tokens(context);
    final completa = ruta.total > 0 && ruta.hechas == ruta.total;
    final descripcion = ruta.descripcion;
    return SuperficieIdentidad(
      key: ValueKey('ruta_${ruta.id}'),
      margen: const EdgeInsets.only(bottom: AppSpacing.sm),
      onTap: () => unawaited(abrirRuta(context, ruta.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ruta.titulo, style: texto.titleMedium),
          if (descripcion != null && descripcion.isNotEmpty)
            Text(
              descripcion,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: texto.bodySmall?.copyWith(color: t.textMuted),
            ),
          const SizedBox(height: AppSpacing.sm),
          BarraProgreso(valor: ruta.total == 0 ? 0 : ruta.hechas / ruta.total),
          const SizedBox(height: AppSpacing.xs),
          if (completa)
            Row(
              children: [
                Icon(LucideIcons.circleCheckBig, size: 16, color: t.success),
                const SizedBox(width: AppSpacing.xs),
                Expanded(child: Text(l.rutaCompleta, style: texto.bodySmall)),
              ],
            )
          else
            Text(
              l.hoyRutaProgreso(ruta.hechas, ruta.total),
              style: texto.bodySmall,
            ),
        ],
      ),
    );
  }
}
