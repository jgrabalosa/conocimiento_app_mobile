import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';
import '../models/ruta.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/barras_sistema.dart';
import '../theme/color_rama.dart';
import '../widgets/brinco.dart';
import '../widgets/cabecera_ruta.dart';
import '../widgets/error_carga.dart';
import '../widgets/paso_ruta.dart';
import 'pildora_screen.dart';

Future<void> abrirRuta(BuildContext context, int rutaId) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => RutaScreen(rutaId: rutaId)));

/// La píldora que toca ahora: la primera, en orden, de un nivel abierto a la
/// que le falta el reto; si no hay, la primera nueva o en cola. Solo elige a
/// quién destacar: no abre ni cierra nada. `null` con la ruta completa.
PildoraResumen? siguienteDe(RutaDetalle detalle) {
  final abiertas = [
    for (final n in detalle.niveles)
      if (n.abierto) ...n.pildoras,
  ];
  for (final p in abiertas) {
    if (p.estado == EstadoPildora.faltaReto) return p;
  }
  for (final p in abiertas) {
    if (p.estado == EstadoPildora.nueva || p.estado == EstadoPildora.enCola) {
      return p;
    }
  }
  return null;
}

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
    if (detalle != null) {
      // Sin `AppBar`: la cabecera lleva el «atrás».
      return Scaffold(
        body: _Camino(
          detalle: detalle,
          completados: _completados,
          alTocar: _tocar,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: FondoIdentidad()),
          SafeArea(child: _cuerpo(context, _error)),
        ],
      ),
    );
  }

  Widget _cuerpo(BuildContext context, Object? error) {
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

class _Camino extends StatefulWidget {
  const _Camino({
    required this.detalle,
    required this.completados,
    required this.alTocar,
  });

  final RutaDetalle detalle;
  final Map<int, int> completados;
  final void Function(PildoraResumen, NivelRuta) alTocar;

  @override
  State<_Camino> createState() => _CaminoState();
}

class _CaminoState extends State<_Camino> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detalle = widget.detalle;
    final ruta = detalle.ruta;
    final t = tokens(context);
    // El detalle no trae el color: todas sus píldoras son de la misma rama.
    final ramas = detalle.niveles
        .expand((n) => n.pildoras)
        .map((p) => p.rama)
        .nonNulls;
    final color = ramas.map((r) => r.color).nonNulls.firstOrNull;
    final siguiente = siguienteDe(detalle);
    final lista = ListView(
      controller: _scroll,
      padding: EdgeInsets.zero,
      children: [
        CabeceraRuta(
          key: const ValueKey('ruta_cabecera'),
          ruta: ruta,
          colorRama: color,
          codigoRama: ramas.firstOrNull?.codigo,
          nombreRama: ramas.firstOrNull?.nombre,
          alVolver: () => unawaited(Navigator.of(context).maybePop()),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  for (final nivel in detalle.niveles)
                    _Nivel(
                      nivel: nivel,
                      siguienteId: siguiente?.id,
                      completado: widget.completados[nivel.nivel] ?? 0,
                      alTocar: widget.alTocar,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
    return ListenableBuilder(
      listenable: _scroll,
      builder: (context, _) {
        final subida = _scroll.hasClients && _scroll.offset > 0;
        return BarrasSistema(
          // La hora, sobre el color de la cabecera; al subir, sobre el fondo.
          arriba: subida ? t.bg : colorDeRama(context, color),
          abajo: t.bg,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(child: FondoIdentidad()),
              SafeArea(top: false, child: lista),
              if (subida)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: MediaQuery.paddingOf(context).top,
                  child: IgnorePointer(child: ColoredBox(color: t.bg)),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Nivel extends StatelessWidget {
  const _Nivel({
    required this.nivel,
    required this.siguienteId,
    required this.completado,
    required this.alTocar,
  });

  final NivelRuta nivel;

  /// La píldora destacada de la ruta, si es de este nivel.
  final int? siguienteId;

  /// Señal del brinco de la cabecera.
  final int completado;
  final void Function(PildoraResumen, NivelRuta) alTocar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final t = tokens(context);
    final cerrado = !nivel.abierto;
    // Del nivel cerrado solo se enseña lo ya leído.
    final ps = [
      for (final p in nivel.pildoras)
        if (!cerrado || p.estado != EstadoPildora.bloqueada) p,
    ];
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
            child: ps[i].id == siguienteId
                ? _Destacada(
                    key: ValueKey('pildora_${ps[i].id}'),
                    pildora: ps[i],
                    alTocar: () => alTocar(ps[i], nivel),
                  )
                : _FilaCamino(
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

/// Una píldora del camino, sin tarjeta: título y detalle.
class _FilaCamino extends StatelessWidget {
  const _FilaCamino({super.key, required this.pildora, required this.alTocar});

  final PildoraResumen pildora;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final texto = Theme.of(context).textTheme;
    final detalle = switch (pildora.estado) {
      EstadoPildora.hecha => l.estadoHecha,
      EstadoPildora.faltaReto => l.estadoFaltaReto,
      EstadoPildora.bloqueada => l.estadoBloqueada,
      _ => l.pildoraMinutos(pildora.minutos),
    };
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '${pildora.titulo}, $detalle',
      onTap: alTocar,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56 - AppSpacing.md),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pildora.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: texto.titleMedium?.copyWith(
                    color: pildora.estado == EstadoPildora.bloqueada
                        ? t.textMuted
                        : null,
                  ),
                ),
                Text(
                  detalle,
                  style: texto.bodySmall?.copyWith(
                    color: pildora.estado == EstadoPildora.faltaReto
                        ? t.pointsText
                        : t.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// La siguiente: en una tarjeta, con su botón.
class _Destacada extends StatelessWidget {
  const _Destacada({super.key, required this.pildora, required this.alTocar});

  final PildoraResumen pildora;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final texto = Theme.of(context).textTheme;
    final faltaReto = pildora.estado == EstadoPildora.faltaReto;
    return SuperficieIdentidad(
      margen: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(pildora.titulo, style: texto.titleMedium),
          Text(
            faltaReto ? l.estadoFaltaReto : l.pildoraMinutos(pildora.minutos),
            style: texto.bodySmall?.copyWith(
              color: faltaReto ? t.pointsText : t.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
            key: const ValueKey('ruta_seguir'),
            onPressed: alTocar,
            child: Text(faltaReto ? l.hoyContestar : l.hoyLeer),
          ),
        ],
      ),
    );
  }
}
