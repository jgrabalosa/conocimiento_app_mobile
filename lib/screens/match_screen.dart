import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/match.dart';
import '../models/pestana.dart';
import '../models/temas.dart';
import '../services/analytics_conocimiento.dart';
import '../services/api_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/carta_match.dart';
import '../widgets/error_carga.dart';
import '../widgets/escribirnos.dart';
import '../widgets/hoja_temas.dart';
import 'pildora_screen.dart';

/// Match: una píldora en grande y qué hacer con ella.
///
/// Las trae de unas cuantas en unas cuantas y pide más antes de quedarse sin
/// ellas: entre una y otra no se espera. Lo que se decide se envía de fondo y
/// en orden. El azar, los candados y los finales son del servidor.
class MatchScreen extends StatefulWidget {
  const MatchScreen({super.key, this.activa = true});

  /// Si es la pestaña que se ve.
  final bool activa;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  /// Con estas o menos en la mano, se piden más.
  static const int _pocas = 2;

  ServiciosConocimiento? _servicios;

  /// Las que quedan por enseñar; la primera es la que se ve.
  List<TarjetaMatch> _mano = [];

  /// Decididas y aún sin confirmar por el servidor, que podría repetirlas.
  final List<int> _enVuelo = [];

  /// Los envíos, uno detrás de otro: un «Deshacer» no adelanta a su «No».
  Future<void> _envios = Future.value();

  /// La respuesta sin píldoras, con su porqué: lo que se enseña sin nada en la
  /// mano.
  LoteMatch? _fin;
  Object? _error;

  /// Cuántas puede leer sin conexión. Se mira al fallar.
  int _guardadas = 0;
  bool _pidiendo = false;

  /// No hay más que las de la mano: no se vuelve a pedir hasta acabarla.
  bool _agotado = false;

  /// Sube al empezar de cero: lo pedido antes ya no vale.
  int _vuelta = 0;

  /// La del último «No», mientras se puede deshacer.
  TarjetaMatch? _apartada;

  /// Lo último que se mandó no se guardó, y su carta ha vuelto.
  bool _fallo = false;

  /// Cambia con cada decisión: una carta que vuelve es otra, y se puede tocar.
  int _turno = 0;

  CuentaSubtema? get _solo => _servicios!.soloSubtema.value;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    s.cambios.addListener(_alCambiar);
    s.temasCambiados.addListener(_deCero);
    s.soloSubtema.addListener(_deCero);
    unawaited(_rellenar());
  }

  @override
  void didUpdateWidget(MatchScreen anterior) {
    super.didUpdateWidget(anterior);
    // Al volver a la pestaña tras un fallo, se prueba otra vez.
    if (widget.activa && !anterior.activa && _error != null) _reintentar();
  }

  @override
  void dispose() {
    _servicios?.cambios.removeListener(_alCambiar);
    _servicios?.temasCambiados.removeListener(_deCero);
    _servicios?.soloSubtema.removeListener(_deCero);
    super.dispose();
  }

  /// Otros temas u otro filtro: lo de la mano ya no vale.
  void _deCero() {
    if (!mounted) return;
    setState(() {
      _vuelta++;
      _pidiendo = false;
      _mano = [];
      _fin = null;
      _error = null;
      _agotado = false;
      _apartada = null;
      _fallo = false;
    });
    unawaited(_rellenar());
  }

  /// Se ha leído algo, o ha cambiado lo que tiene: puede haber más que antes.
  /// Lo de la mano sigue valiendo.
  void _alCambiar() {
    _agotado = false;
    if (_mano.isEmpty && _error == null) unawaited(_rellenar());
  }

  void _reintentar() {
    setState(() => _error = null);
    unawaited(_rellenar());
  }

  Future<void> _rellenar() async {
    if (_pidiendo || _mano.length > _pocas) return;
    if (_agotado && _mano.isNotEmpty) return;
    _pidiendo = true;
    final vuelta = _vuelta;
    final excluir = {for (final t in _mano) t.id, ..._enVuelo};
    var otraVez = false;
    try {
      final lote = await _servicios!.api.match(
        subtemaId: _solo?.id,
        excluir: excluir,
      );
      if (!mounted || vuelta != _vuelta) return;
      setState(() {
        final ya = {for (final t in _mano) t.id, ..._enVuelo};
        _mano = [..._mano, ...lote.tarjetas.where((t) => !ya.contains(t.id))];
        _error = null;
        _agotado = lote.tarjetas.isEmpty;
        _fin = lote.tarjetas.isEmpty && (lote.fin != null || excluir.isEmpty)
            ? lote
            : null;
      });
      // Solo quedaban las que se acaban de decidir: con los envíos hechos, se
      // sabe qué hay de verdad.
      otraVez = _mano.isEmpty && _fin == null;
    } catch (e) {
      final guardadas = (await _servicios!.copias.guardadas()).length;
      if (!mounted || vuelta != _vuelta) return;
      _guardadas = guardadas;
      // Con cartas en la mano no se dice nada: se volverá a pedir.
      setState(() => _error = _mano.isEmpty ? e : null);
    } finally {
      if (vuelta == _vuelta) _pidiendo = false;
    }
    if (otraVez) {
      await _envios;
      if (mounted && vuelta == _vuelta) unawaited(_rellenar());
    }
  }

  /// Manda algo sobre [id] detrás de lo que ya esté en camino.
  void _mandar(
    int id,
    Future<void> Function() accion, {
    VoidCallback? alHacer,
    VoidCallback? alFallar,
  }) {
    _enVuelo.add(id);
    _envios = _envios.then((_) async {
      var hecho = true;
      try {
        await accion();
      } catch (_) {
        hecho = false;
      }
      _enVuelo.remove(id);
      if (mounted) (hecho ? alHacer : alFallar)?.call();
    });
  }

  void _decidir(TarjetaMatch t, DecisionMatch decision) {
    unawaited(AnalyticsConocimiento.match(decision.name));
    final s = _servicios!;
    setState(() {
      _turno++;
      _fallo = false;
      _mano = [..._mano]..remove(t);
      _apartada = decision == DecisionMatch.no ? t : null;
    });
    switch (decision) {
      case DecisionMatch.no:
        // Si falla, lo peor es que vuelva a salir otro día.
        _mandar(t.id, () => s.api.descartar(t.id));
      case DecisionMatch.luego:
        final vuelta = _vuelta;
        _mandar(
          t.id,
          () => s.api.ponerEnCola(t.id),
          alHacer: s.avisarCambio,
          alFallar: () {
            if (vuelta != _vuelta) return;
            setState(() {
              _turno++;
              _fallo = true;
              _mano = [t, ..._mano];
            });
          },
        );
      case DecisionMatch.leer:
        _mandar(t.id, () => s.api.ponerEnCola(t.id), alHacer: s.avisarCambio);
        unawaited(abrirPildora(context, t.id));
    }
    unawaited(_rellenar());
  }

  void _deshacer() {
    final t = _apartada;
    if (t == null) return;
    setState(() {
      _turno++;
      _apartada = null;
      _fin = null;
      _error = null;
      _mano = [t, ..._mano.where((o) => o.id != t.id)];
    });
    unawaited(AnalyticsConocimiento.match('deshacer'));
    _mandar(t.id, () => _servicios!.api.deshacerDescarte(t.id));
  }

  void _aBiblioteca() =>
      _servicios!.pedirPestana(PestanaConocimiento.biblioteca);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecera(context, l),
        if (_fallo) _aviso(context, l.matchErrorCola),
        Expanded(child: _cuerpo(context, l)),
      ],
    );
  }

  /// «Deshacer» a la izquierda, con su sitio siempre reservado, y «Tus temas» a
  /// la derecha. Debajo, si se mira un solo subtema, cuál.
  Widget _cabecera(BuildContext context, AppLocalizations l) {
    final conIcono = MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    final solo = _solo;
    Widget boton(String clave, String texto, IconData icono, VoidCallback al) =>
        TextButton(
          key: ValueKey(clave),
          onPressed: al,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (conIcono) ...[
                Icon(icono, size: 18),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (_apartada == null)
                const SizedBox.shrink()
              else
                Flexible(
                  child: boton(
                    'match_deshacer',
                    l.matchDeshacer,
                    LucideIcons.undo2,
                    _deshacer,
                  ),
                ),
              Flexible(
                child: boton(
                  'match_temas',
                  l.temasTitulo,
                  LucideIcons.slidersHorizontal,
                  () => unawaited(mostrarHojaTemas(context)),
                ),
              ),
            ],
          ),
          if (solo != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: InputChip(
                key: const ValueKey('match_solo'),
                label: Text(l.matchSolo(solo.titulo)),
                deleteIcon: const Icon(LucideIcons.x, size: 18),
                deleteButtonTooltipMessage: l.matchVerTodos,
                onPressed: _quitarSolo,
                onDeleted: _quitarSolo,
              ),
            ),
        ],
      ),
    );
  }

  void _quitarSolo() => _servicios!.verSolo(null);

  Widget _aviso(BuildContext context, String texto) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    child: Semantics(
      liveRegion: true,
      child: Text(
        texto,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: tokens(context).text),
      ),
    ),
  );

  Widget _cuerpo(BuildContext context, AppLocalizations l) {
    final t = _mano.firstOrNull;
    if (t != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: CartaMatch(
          key: ValueKey('carta_${t.id}_$_turno'),
          tarjeta: t,
          alDecidir: (d) => _decidir(t, d),
        ),
      );
    }
    final error = _error;
    if (error != null) return _pintarError(l, error);
    final fin = _fin;
    if (fin == null) return const Center(child: CircularProgressIndicator());
    return _pintarFin(l, fin);
  }

  /// Sin conexión no hay Match, pero sí lo guardado en el móvil.
  Widget _pintarError(AppLocalizations l, Object error) {
    final guardadas = _guardadas;
    return Column(
      children: [
        Expanded(
          child: esSinRed(error) && guardadas > 0
              ? EstadoVacio(
                  titulo: l.matchSinConexionTitulo,
                  texto: l.matchSinConexionTexto(guardadas),
                  textoAccion: l.matchIrBiblioteca,
                  alAccion: _aBiblioteca,
                )
              : ErrorCarga(error: error, onReintentar: _reintentar),
        ),
        TextButton(
          key: const ValueKey('match_error_otra'),
          onPressed: guardadas > 0 && esSinRed(error)
              ? _reintentar
              : _aBiblioteca,
          child: Text(
            guardadas > 0 && esSinRed(error)
                ? l.errorReintentar
                : l.matchIrBiblioteca,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }

  Widget _pintarFin(AppLocalizations l, LoteMatch fin) {
    final (titulo, texto, accion, al) = switch (fin.fin) {
      FinMatch.cerradas => (
        l.matchCerradasTitulo,
        l.matchCerradasTexto,
        l.matchIrBiblioteca,
        _aBiblioteca,
      ),
      FinMatch.subtema => (
        l.matchSubtemaTitulo(_solo?.titulo ?? ''),
        l.matchSubtemaTexto,
        l.matchVerTodos,
        _quitarSolo,
      ),
      FinMatch.porLeer => (
        l.matchPorLeerTitulo,
        fin.hayMas ? l.matchPorLeerTextoMas : l.matchPorLeerTexto,
        l.matchIrBiblioteca,
        _aBiblioteca,
      ),
      FinMatch.sinPildoras => (
        l.matchSinPildorasTitulo,
        l.matchSinPildorasTexto,
        l.errorReintentar,
        _deCero,
      ),
      FinMatch.todoLeido || null when fin.hayMas => (
        l.matchTodoTemasTitulo,
        l.matchTodoTemasTexto,
        l.temasTitulo,
        () => unawaited(mostrarHojaTemas(context)),
      ),
      FinMatch.todoLeido || null => (
        l.matchTodoTitulo,
        l.matchTodoTexto,
        l.matchTodoAccion,
        () => unawaited(escribirnos(context)),
      ),
    };
    return EstadoVacio(
      titulo: titulo,
      texto: texto,
      textoAccion: accion,
      alAccion: al,
    );
  }
}

/// Abre Match encima de lo que haya (de momento, desde Explorar).
Future<void> abrirMatch(BuildContext context) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (context) => Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.matchTitulo)),
      body: const Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: FondoIdentidad()),
          SafeArea(child: MatchScreen()),
        ],
      ),
    ),
  ),
);
