import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/match.dart';
import '../models/pestana.dart';
import '../models/recuerdo.dart';
import '../models/temas.dart';
import '../services/analytics_conocimiento.dart';
import '../services/api_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/carta_match.dart';
import '../widgets/error_carga.dart';
import '../widgets/escribirnos.dart';
import '../widgets/hoja_temas.dart';
import '../widgets/tarjeta_recuerdo.dart';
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

class _MatchScreenState extends State<MatchScreen> with WidgetsBindingObserver {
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

  /// Cuántas puede leer sin conexión. Se mira al fallar o si tarda.
  int _guardadas = 0;

  /// Lo que se espera sin nada en la mano antes de ofrecer las guardadas.
  static const Duration _paciencia = Duration(seconds: 4);
  Timer? _reloj;

  /// Sin nada en la mano y el servidor tarda.
  bool _tarda = false;

  /// La idea de otro día por la que se pregunta, delante de la primera carta.
  Recuerdo? _recuerdo;
  bool _pidiendo = false;

  /// No hay más que las de la mano: no se vuelve a pedir hasta acabarla.
  bool _agotado = false;

  /// Sube al empezar de cero: lo pedido antes ya no vale.
  int _vuelta = 0;

  /// La última decidida, mientras se puede deshacer. Una leída ya no.
  TarjetaMatch? _apartada;

  /// Lo último ha sido un corazón y se ha dejado para otro rato: se dice dónde
  /// está.
  bool _aLaBiblioteca = false;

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
    WidgetsBinding.instance.addObserver(this);
    unawaited(_rellenar());
    unawaited(_mirarRecuerdo());
  }

  /// La app vuelve con Match delante: puede ser otro día.
  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed && widget.activa) {
      unawaited(_mirarRecuerdo());
    }
  }

  /// «¿Te acuerdas de esta idea?», la de la última píldora de otro día.
  /// Mientras no haya retos: con ellos, preguntar es cosa suya.
  Future<void> _mirarRecuerdo() async {
    final s = _servicios!;
    if (_recuerdo != null || s.retosActivos || _solo != null) return;
    final r = await s.copias.recuerdoDeHoy(s.ahora());
    if (r == null || !mounted || _recuerdo != null) return;
    setState(() => _recuerdo = r);
  }

  void _cerrarRecuerdo(String respuesta) {
    final r = _recuerdo;
    if (r == null) return;
    unawaited(AnalyticsConocimiento.recuerdo(respuesta));
    unawaited(_servicios!.copias.olvidarRecuerdo());
    setState(() => _recuerdo = null);
    if (respuesta == 'releer') unawaited(abrirPildora(context, r.pildoraId));
  }

  @override
  void didUpdateWidget(MatchScreen anterior) {
    super.didUpdateWidget(anterior);
    // En la Biblioteca se puede leer o quitar: al volver, ya no se sabe si espera.
    if (!widget.activa && anterior.activa && _aLaBiblioteca) {
      _aLaBiblioteca = false;
      _apartada = null;
    }
    // Al volver a la pestaña tras un fallo, se prueba otra vez.
    if (widget.activa && !anterior.activa) {
      if (_error != null) _reintentar();
      unawaited(_mirarRecuerdo());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reloj?.cancel();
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
      _aLaBiblioteca = false;
      _tarda = false;
      _fallo = false;
    });
    unawaited(_rellenar());
  }

  /// Sin nada en la mano, si el servidor tarda se ofrecen las guardadas; la
  /// petición sigue, y lo que llegue sale solo.
  void _ponerReloj() {
    _reloj?.cancel();
    if (_mano.isNotEmpty) return;
    _reloj = Timer(_paciencia, () async {
      final guardadas = await _sinLeer();
      if (!mounted || !_pidiendo || _mano.isNotEmpty || guardadas == 0) return;
      setState(() {
        _guardadas = guardadas;
        _tarda = true;
      });
    });
  }

  /// Las guardadas en el móvil que faltan por leer: lo acabado sin red espera en
  /// la cola y su copia sigue ahí.
  Future<int> _sinLeer() async {
    final s = _servicios!;
    final leidas = {
      for (final p in s.colaLecturas.pendientes.value) p.peticion.pildoraId,
    };
    return (await s.copias.guardadas()).difference(leidas).length;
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
    _ponerReloj();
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
        _tarda = false;
        _agotado = lote.tarjetas.isEmpty;
        _fin = lote.tarjetas.isEmpty && (lote.fin != null || excluir.isEmpty)
            ? lote
            : null;
      });
      // Solo quedaban las que se acaban de decidir: con los envíos hechos, se
      // sabe qué hay de verdad.
      otraVez = _mano.isEmpty && _fin == null;
    } catch (e) {
      final guardadas = await _sinLeer();
      if (!mounted || vuelta != _vuelta) return;
      _guardadas = guardadas;
      // Con cartas en la mano no se dice nada: se volverá a pedir.
      setState(() {
        _error = _mano.isEmpty ? e : null;
        _tarda = false;
      });
    } finally {
      if (vuelta == _vuelta) {
        _pidiendo = false;
        _reloj?.cancel();
      }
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
      _aLaBiblioteca = false;
    });
    switch (decision) {
      case DecisionMatch.no:
        // Si falla, lo peor es que vuelva a salir otro día.
        _mandar(t.id, () => s.api.descartar(t.id));
      case DecisionMatch.si:
        unawaited(_abrir(t));
    }
    unawaited(_rellenar());
  }

  /// El corazón: la abre por su portada y la deja en «Por leer», donde espera si
  /// se cierra sin leerla.
  Future<void> _abrir(TarjetaMatch t) async {
    final s = _servicios!;
    final vuelta = _vuelta;
    var cerrada = false, leida = false, perdida = false;
    // El envío y quien lee van cada uno a su ritmo: mira el último en llegar.
    void mirar() {
      if (!mounted || !cerrada || leida || vuelta != _vuelta) return;
      // Deshecha mientras tanto: ya está de vuelta.
      if (_mano.any((o) => o.id == t.id)) return;
      setState(() {
        _apartada = perdida ? null : t;
        _aLaBiblioteca = !perdida;
        if (!perdida) return;
        _turno++;
        _fallo = true;
        _mano = [t, ..._mano];
      });
    }

    _mandar(
      t.id,
      () => s.api.ponerEnCola(t.id),
      alHacer: s.avisarCambio,
      alFallar: () {
        perdida = true;
        mirar();
      },
    );
    await abrirPildora(context, t.id, alLeerla: () => leida = true);
    cerrada = true;
    mirar();
  }

  void _deshacer() {
    final t = _apartada;
    if (t == null) return;
    final s = _servicios!;
    final deCorazon = _aLaBiblioteca;
    setState(() {
      _turno++;
      _apartada = null;
      _aLaBiblioteca = false;
      _fin = null;
      _error = null;
      _mano = [t, ..._mano.where((o) => o.id != t.id)];
    });
    unawaited(AnalyticsConocimiento.match('deshacer'));
    if (!deCorazon) return _mandar(t.id, () => s.api.deshacerDescarte(t.id));
    // Quitarla de «Por leer» es, para el servidor, un «No»: se deshace también.
    _mandar(t.id, () async {
      await s.api.quitarDeCola(t.id);
      await s.api.deshacerDescarte(t.id);
    }, alHacer: s.avisarCambio);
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
        Expanded(child: _cuerpo(context, l)),
        // Con carta, el botón va con los suyos; sin ella, aquí.
        if (_apartada != null &&
            _mano.isEmpty &&
            (_recuerdo == null || _solo != null))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Center(
              child: TextButton.icon(
                key: const ValueKey('match_deshacer'),
                onPressed: _deshacer,
                icon: const Icon(LucideIcons.undo2, size: 18),
                label: Text(l.matchDeshacer),
              ),
            ),
          ),
      ],
    );
  }

  /// A la izquierda, qué ha pasado con la última; a la derecha, «Tus temas».
  /// Debajo, si se mira un solo subtema, cuál.
  Widget _cabecera(BuildContext context, AppLocalizations l) {
    final conIcono = MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    final solo = _solo;
    final aviso = _fallo
        ? l.matchErrorCola
        : _aLaBiblioteca
        ? l.matchGuardada
        : null;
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
            children: [
              Expanded(child: aviso == null ? const SizedBox() : _aviso(aviso)),
              TextButton(
                key: const ValueKey('match_temas'),
                onPressed: () => unawaited(mostrarHojaTemas(context)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (conIcono) ...[
                      const Icon(LucideIcons.slidersHorizontal, size: 18),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Text(l.temasTitulo),
                  ],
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

  Widget _aviso(String texto) => Padding(
    padding: const EdgeInsets.only(left: AppSpacing.sm),
    child: Semantics(
      liveRegion: true,
      child: Text(
        texto,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: tokens(context).text),
      ),
    ),
  );

  Widget _cuerpo(BuildContext context, AppLocalizations l) {
    // Quien viene a buscar una de un tema, primero su carta.
    final recuerdo = _solo == null ? _recuerdo : null;
    if (recuerdo != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: TarjetaRecuerdo(
          key: ValueKey('recuerdo_${recuerdo.pildoraId}'),
          recuerdo: recuerdo,
          alAcordarse: () => _cerrarRecuerdo('si'),
          alReleer: () => _cerrarRecuerdo('releer'),
          alSaltar: () => _cerrarRecuerdo('ahora_no'),
        ),
      );
    }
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
          siguiente: _mano.elementAtOrNull(1),
          alDecidir: (d) => _decidir(t, d),
          alDeshacer: _apartada == null ? null : _deshacer,
        ),
      );
    }
    final error = _error;
    if (error != null) return _pintarError(l, error);
    final fin = _fin;
    if (fin == null && _tarda) {
      return EstadoVacio(
        key: const ValueKey('match_tarda'),
        titulo: l.matchLentoTitulo,
        texto: l.matchLentoTexto(_guardadas),
        textoAccion: l.matchIrBiblioteca,
        alAccion: _aBiblioteca,
      );
    }
    if (fin == null) return const Center(child: CircularProgressIndicator());
    return _pintarFin(l, fin);
  }

  /// Sin conexión no hay Match, pero sí lo guardado en el móvil. Sin nada
  /// guardado, la Biblioteca tampoco abriría: no se manda allí a nadie.
  Widget _pintarError(AppLocalizations l, Object error) {
    final sinRed = esSinRed(error);
    final guardadas = _guardadas;
    final conGuardadas = sinRed && guardadas > 0;
    return Column(
      children: [
        Expanded(
          child: conGuardadas
              ? EstadoVacio(
                  titulo: l.matchSinConexionTitulo,
                  texto: l.matchSinConexionTexto(guardadas),
                  textoAccion: l.matchIrBiblioteca,
                  alAccion: _aBiblioteca,
                )
              : ErrorCarga(error: error, onReintentar: _reintentar),
        ),
        if (conGuardadas || !sinRed)
          TextButton(
            key: const ValueKey('match_error_otra'),
            onPressed: conGuardadas ? _reintentar : _aBiblioteca,
            child: Text(conGuardadas ? l.errorReintentar : l.matchIrBiblioteca),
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
