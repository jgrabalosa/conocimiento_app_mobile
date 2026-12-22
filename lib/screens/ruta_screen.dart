import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';
import '../models/ruta.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/color_rama.dart';
import '../widgets/brinco.dart';
import '../widgets/error_carga.dart';
import '../widgets/fila_pildora.dart';
import '../widgets/paso_ruta.dart';
import 'pildora_screen.dart';

Future<void> abrirRuta(BuildContext context, int rutaId) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => RutaScreen(rutaId: rutaId)));

/// Una ruta: sus niveles de arriba abajo, con las píldoras como pasos de un
/// camino. El candado lo pone el servidor; aquí solo se pinta.
class RutaScreen extends StatefulWidget {
  const RutaScreen({super.key, required this.rutaId});

  final int rutaId;

  @override
  State<RutaScreen> createState() => _RutaScreenState();
}

class _RutaScreenState extends State<RutaScreen> {
  ServiciosConocimiento? _servicios;
  RutaDetalle? _detalle;
  Object? _error;

  /// Cuenta las peticiones: solo la última pedida pinta lo que llega.
  int _vuelta = 0;

  /// Cuántas veces se ha completado cada nivel (por su número) mientras esta
  /// pantalla estaba abierta: la señal del brinco de su cabecera.
  final Map<int, int> _completados = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    s.cambios.addListener(_alCambiar);
    unawaited(_pedir());
  }

  @override
  void dispose() {
    _servicios?.cambios.removeListener(_alCambiar);
    super.dispose();
  }

  void _alCambiar() => unawaited(_pedir());

  Future<void> _pedir() async {
    final vuelta = ++_vuelta;
    try {
      final nuevo = await _servicios!.api.ruta(widget.rutaId);
      if (!mounted || vuelta != _vuelta) return;
      final antes = _detalle;
      setState(() {
        if (antes != null) _contarCompletados(antes, nuevo);
        _detalle = nuevo;
        _error = null;
      });
    } catch (e) {
      if (!mounted || vuelta != _vuelta) return;
      if (_detalle == null) setState(() => _error = e);
    }
  }

  /// Suma uno a cada nivel que antes estaba a medias y ahora está completo.
  /// Solo mira `hechas` y `total`, que vienen del servidor.
  void _contarCompletados(RutaDetalle antes, RutaDetalle ahora) {
    final previos = {for (final n in antes.niveles) n.nivel: n};
    for (final n in ahora.niveles) {
      final p = previos[n.nivel];
      if (p == null) continue;
      if (p.hechas < p.total && n.total > 0 && n.hechas >= n.total) {
        _completados[n.nivel] = (_completados[n.nivel] ?? 0) + 1;
      }
    }
  }

  void _reintentar() {
    setState(() => _error = null);
    unawaited(_pedir());
  }

  void _tocar(PildoraResumen p, NivelRuta nivel) {
    if (p.estado == EstadoPildora.bloqueada) {
      final l = AppLocalizations.of(context)!;
      final mensajes = ScaffoldMessenger.of(context);
      mensajes.hideCurrentSnackBar();
      mensajes.showSnackBar(SnackBar(content: Text(_textoCandado(l, nivel))));
      return;
    }
    unawaited(abrirPildora(context, p.id));
  }

  @override
  Widget build(BuildContext context) {
    final detalle = _detalle;
    final error = _error;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(detalle?.ruta.titulo ?? '')),
      body: Stack(
        children: [
          const Positioned.fill(child: FondoIdentidad()),
          SafeArea(child: _cuerpo(context, detalle, error)),
        ],
      ),
    );
  }

  Widget _cuerpo(BuildContext context, RutaDetalle? detalle, Object? error) {
    if (detalle != null) {
      return _Camino(
        detalle: detalle,
        completados: _completados,
        alTocar: _tocar,
      );
    }
    if (error == null) return const Center(child: CircularProgressIndicator());
    final l = AppLocalizations.of(context)!;
    if (error is ApiException && error.codigoEstado == 404) {
      return EstadoVacio(
        titulo: l.rutaNoEstaTitulo,
        texto: l.rutaNoEstaTexto,
        textoAccion: l.pildoraVolver,
        alAccion: () => Navigator.of(context).maybePop(),
      );
    }
    return ErrorCarga(error: error, onReintentar: _reintentar);
  }
}

String _textoCandado(AppLocalizations l, NivelRuta nivel) =>
    nivel.faltan > 0 ? l.rutaCerrado(nivel.faltan) : l.rutaCerradoSinCuenta;

class _Camino extends StatelessWidget {
  const _Camino({
    required this.detalle,
    required this.completados,
    required this.alTocar,
  });

  final RutaDetalle detalle;
  final Map<int, int> completados;
  final void Function(PildoraResumen, NivelRuta) alTocar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final t = tokens(context);
    final ruta = detalle.ruta;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (ruta.descripcion != null && ruta.descripcion!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(ruta.descripcion!, style: texto.bodyMedium),
                  ),
                BarraProgreso(
                  valor: ruta.total == 0 ? 0 : ruta.hechas / ruta.total,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l.hoyRutaProgreso(ruta.hechas, ruta.total),
                  style: texto.bodySmall?.copyWith(color: t.textMuted),
                ),
                const SizedBox(height: AppSpacing.lg),
                for (final nivel in detalle.niveles)
                  _Nivel(
                    nivel: nivel,
                    completado: completados[nivel.nivel] ?? 0,
                    alTocar: alTocar,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Nivel extends StatelessWidget {
  const _Nivel({
    required this.nivel,
    required this.completado,
    required this.alTocar,
  });

  final NivelRuta nivel;

  /// Señal del brinco de la cabecera.
  final int completado;
  final void Function(PildoraResumen, NivelRuta) alTocar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final t = tokens(context);
    final cerrado = !nivel.abierto;
    final ps = nivel.pildoras;
    return Column(
      key: ValueKey('nivel_${nivel.nivel}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Brinco(
          senal: completado,
          crece: 1.08,
          alSaltar: () => unawaited(HapticFeedback.heavyImpact()),
          child: Row(
            children: [
              if (cerrado) ...[
                Icon(LucideIcons.lock, size: 16, color: t.textMuted),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.rutaNivel(nivel.nivel),
                    style: texto.titleMedium,
                  ),
                ),
              ),
              Text(
                l.hoyRutaProgreso(nivel.hechas, nivel.total),
                style: texto.bodySmall?.copyWith(color: t.textMuted),
              ),
            ],
          ),
        ),
        if (cerrado)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              _textoCandado(l, nivel),
              style: texto.bodySmall?.copyWith(color: t.textMuted),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < ps.length; i++)
          PasoRuta(
            color: cerrado
                ? t.inactivo
                : colorDeRama(context, ps[i].rama?.color),
            hecho: ps[i].estado == EstadoPildora.hecha,
            primero: i == 0,
            ultimo: i == ps.length - 1,
            child: FilaPildora(
              key: ValueKey('pildora_${ps[i].id}'),
              pildora: ps[i],
              alTocar: () => alTocar(ps[i], nivel),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}
