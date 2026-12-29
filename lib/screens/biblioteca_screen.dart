import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/biblioteca.dart';
import '../models/pestana.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/color_rama.dart';
import '../widgets/celda_pildora.dart';
import '../widgets/coleccion_subtema.dart';
import '../widgets/error_carga.dart';
import '../widgets/hoja_tapada.dart';
import '../widgets/hoja_tema.dart';
import '../widgets/hoja_temas.dart';
import 'ir_a_logro.dart';
import 'pildora_screen.dart';

/// Qué se enseña de lo suyo.
enum FiltroBiblioteca { todas, porLeer, leidas, guardadas }

/// Biblioteca: la colección de cada subtema, con lo suyo y lo que le falta. El
/// cuerpo de la pestaña (el shell pone el fondo y la barra).
class BibliotecaScreen extends StatefulWidget {
  const BibliotecaScreen({super.key, required this.activa});

  /// Si es la pestaña que se ve.
  final bool activa;

  @override
  State<BibliotecaScreen> createState() => _BibliotecaScreenState();
}

class _BibliotecaScreenState extends State<BibliotecaScreen> {
  ServiciosConocimiento? _servicios;
  Biblioteca? _biblioteca;

  /// Lo que se ve es la copia del móvil: no hay conexión.
  bool _deCopia = false;

  /// Lo que se ve es la copia, mientras contesta el servidor. No se dice: se
  /// lee igual y se cambia sola.
  bool _provisional = false;
  int? _usuario;
  Object? _error;
  FiltroBiblioteca _filtro = FiltroBiblioteca.todas;

  /// El tema que se mira, o `null` para todos.
  int? _temaId;

  /// El apartado de los que ha apagado.
  bool _apagadosAbierto = false;

  /// El de los que no ha empezado.
  bool _sinEmpezarAbierto = false;

  /// Las que se están quitando de «Por leer»: una vez cada una.
  final Set<int> _quitando = {};

  /// Ha cambiado algo mientras no se veía: se relee al volver.
  bool _vieja = false;
  int _vuelta = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    s.cambios.addListener(_alCambiar);
    s.colaLecturas.pendientes.addListener(_alLeerSinConexion);
    unawaited(_cargar());
  }

  @override
  void didUpdateWidget(BibliotecaScreen anterior) {
    super.didUpdateWidget(anterior);
    if (widget.activa &&
        !anterior.activa &&
        (_vieja || _deCopia || _error != null)) {
      unawaited(_cargar());
    }
  }

  @override
  void dispose() {
    _servicios?.cambios.removeListener(_alCambiar);
    _servicios?.colaLecturas.pendientes.removeListener(_alLeerSinConexion);
    super.dispose();
  }

  void _alCambiar() {
    if (widget.activa) {
      unawaited(_cargar());
    } else {
      _vieja = true;
    }
  }

  /// Lo acabado sin conexión se da por leído ya.
  void _alLeerSinConexion() {
    if (mounted) setState(() {});
  }

  Biblioteca? get _alDia => _biblioteca?.conLeidas({
    for (final p in _servicios!.colaLecturas.pendientes.value)
      if (p.usuarioId == _usuario) p.peticion.pildoraId,
  });

  /// La copia del móvil, al momento, mientras contesta el servidor.
  Future<void> _ponerCopia() async {
    final s = _servicios!;
    final usuario = await s.usuarioActual();
    final copia = await s.copias.ultimaBiblioteca();
    if (!mounted || copia == null || _biblioteca != null) return;
    setState(() {
      _usuario = usuario;
      _biblioteca = copia;
      _provisional = true;
    });
  }

  /// Lo que ya se ve se queda mientras llega lo nuevo, y también si falla.
  Future<void> _cargar() async {
    _vieja = false;
    final vuelta = ++_vuelta;
    if (_biblioteca == null) unawaited(_ponerCopia());
    try {
      final usuario = await _servicios!.usuarioActual();
      final (biblioteca: b, :deCopia) = await _servicios!.copias.biblioteca();
      if (!mounted || vuelta != _vuelta) return;
      setState(() {
        _usuario = usuario;
        _biblioteca = b;
        _deCopia = deCopia;
        _provisional = false;
        _error = null;
        if (b.temas.every((t) => t.id != _temaId)) _temaId = null;
      });
    } catch (e) {
      if (!mounted || vuelta != _vuelta) return;
      setState(() => _error = e);
    }
  }

  void _reintentar() {
    setState(() => _error = null);
    unawaited(_cargar());
  }

  /// Fuera de «Por leer»: cuenta como un «No», así que volverá a salir en Match.
  /// Con «Deshacer», por si ha sido sin querer.
  Future<void> _quitar(Celda c) async {
    final l = AppLocalizations.of(context)!;
    final mensajero = ScaffoldMessenger.of(context);
    final s = _servicios!;
    setState(() => _quitando.add(c.id));
    try {
      await s.api.quitarDeCola(c.id);
      s.avisarCambio();
      mensajero
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l.bibliotecaQuitada),
            // Con un botón, Flutter lo dejaría fijo hasta que lo toques.
            persist: false,
            action: SnackBarAction(
              label: l.matchDeshacer,
              onPressed: () => unawaited(_volverAPoner(c)),
            ),
          ),
        );
    } catch (e) {
      if (mounted) {
        MensajesError.enSnackBar(context, e, generico: l.bibliotecaQuitarFallo);
      }
    } finally {
      if (mounted) setState(() => _quitando.remove(c.id));
    }
  }

  Future<void> _volverAPoner(Celda c) async {
    final s = _servicios!;
    try {
      await s.api.ponerEnCola(c.id);
      s.avisarCambio();
    } catch (e) {
      if (mounted) {
        MensajesError.enSnackBar(
          context,
          e,
          generico: AppLocalizations.of(context)!.bibliotecaDeshacerFallo,
        );
      }
    }
  }

  Future<void> _elegirTema(AppLocalizations l, Biblioteca b) async {
    final elegido = await mostrarHojaTema(
      context,
      temas: b.temas,
      elegido: _temaId,
    );
    if (elegido == null || !mounted) return;
    setState(() => _temaId = elegido.id);
  }

  void _abrir(Celda c) => unawaited(abrirPildora(context, c.id));

  void _aMatch() => _servicios!.pedirPestana(PestanaConocimiento.match);

  Future<void> _tapada(Celda c, Coleccion coleccion) async {
    final subtema = coleccion.cuenta;
    final buscar = await mostrarHojaTapada(
      context,
      celda: c,
      subtema: subtema,
      elegido: coleccion.elegido,
    );
    if (!buscar || !mounted) return;
    _servicios!.verSolo(subtema);
    _aMatch();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final b = _alDia;
    final error = _error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecera(context, l),
        if (b != null && b.temas.isNotEmpty) _filtros(l, b),
        if (_deCopia) _sinConexion(l),
        Expanded(
          child: b == null
              ? error == null
                    ? const Center(child: CircularProgressIndicator())
                    : ErrorCarga(error: error, onReintentar: _reintentar)
              : b.temas.isEmpty
              ? EstadoVacio(
                  titulo: l.matchSinPildorasTitulo,
                  texto: l.matchSinPildorasTexto,
                  textoAccion: l.errorReintentar,
                  alAccion: _reintentar,
                )
              : _lista(l, b),
        ),
      ],
    );
  }

  Widget _cabecera(BuildContext context, AppLocalizations l) {
    final conIcono = MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  l.navBiblioteca,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('biblioteca_temas'),
            onPressed: () => unawaited(mostrarHojaTemas(context)),
            child: conIcono
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.slidersHorizontal, size: 18),
                      const SizedBox(width: AppSpacing.sm),
                      Text(l.temasTitulo),
                    ],
                  )
                : Text(l.temasTitulo),
          ),
        ],
      ),
    );
  }

  Widget _sinConexion(AppLocalizations l) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      0,
      AppSpacing.md,
      AppSpacing.sm,
    ),
    child: Semantics(
      liveRegion: true,
      child: Text(
        l.bibliotecaSinConexion,
        key: const ValueKey('biblioteca_sin_conexion'),
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: tokens(context).textMuted),
      ),
    ),
  );

  /// Una sola fila que se desliza: con más de un tema, de cuál; y qué se enseña.
  Widget _filtros(AppLocalizations l, Biblioteca b) {
    Widget fila(List<Widget> chips) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          for (final (i, c) in chips.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            c,
          ],
        ],
      ),
    );
    final tema = b.temas.where((t) => t.id == _temaId).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        fila([
          if (b.temas.length > 1)
            _filtroChip(
              clave: 'biblioteca_tema',
              conMarca: false,
              tooltip: l.bibliotecaTemaElegir,
              etiqueta: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(tema?.nombre ?? l.bibliotecaTema),
                  const SizedBox(width: AppSpacing.xs),
                  const Icon(LucideIcons.chevronDown, size: 16),
                ],
              ),
              elegido: tema != null,
              alTocar: () => unawaited(_elegirTema(l, b)),
            ),
          for (final f in FiltroBiblioteca.values)
            _filtroChip(
              clave: 'filtro_${f.name}',
              etiqueta: Text(switch (f) {
                FiltroBiblioteca.todas => l.bibliotecaTodas,
                FiltroBiblioteca.porLeer => l.bibliotecaPorLeer,
                FiltroBiblioteca.leidas => l.bibliotecaLeidas,
                FiltroBiblioteca.guardadas => l.bibliotecaGuardadas,
              }),
              elegido: _filtro == f,
              alTocar: () => setState(() => _filtro = f),
            ),
        ]),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  Widget _lista(AppLocalizations l, Biblioteca b) {
    final temas = [
      for (final t in b.temas)
        if (_temaId == null || t.id == _temaId) t,
    ];
    final hijos = _filtro == FiltroBiblioteca.todas
        ? _todas(l, b, temas)
        : _filtradas(temas);
    if (hijos.isEmpty) return _nada(l);
    return ListView.separated(
      // Otro filtro, otra lista: empieza arriba.
      key: ValueKey('biblioteca_${_filtro.name}_$_temaId'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      itemCount: hijos.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, i) => hijos[i],
    );
  }

  List<Widget> _todas(
    AppLocalizations l,
    Biblioteca b,
    List<TemaColeccion> temas,
  ) {
    final porLeer = [
      for (final p in b.porLeerConTema)
        if (temas.contains(p.tema)) p,
    ];
    final otros = [
      for (final t in temas)
        for (final s in t.colecciones)
          if ((!s.elegido || s.retirado) && s.tieneAlgo) (t, s),
    ];
    final nuevo = b.temas.every(
      (t) => t.colecciones.every((s) => !s.tieneAlgo),
    );
    bool suyo(Coleccion s) => s.elegido && !s.retirado;
    // Lo empezado, primero; lo que está a cero, plegado. Sin nada
    // empezado de lo que se mira, todo a la vista: si no, quedaría vacío.
    final empezados = [
      for (final t in temas)
        for (final s in t.colecciones)
          if (suyo(s) && s.tieneAlgo) s,
    ];
    final sinEmpezar = [
      if (empezados.isNotEmpty)
        for (final t in temas)
          for (final s in t.colecciones)
            if (suyo(s) && !s.tieneAlgo) (t, s),
    ];
    bool aLaVista(Coleccion s) => suyo(s) && (s.tieneAlgo || empezados.isEmpty);
    return [
      if (nuevo) _texto(l.bibliotecaIntro),
      if (porLeer.isNotEmpty) _filaPorLeer(l, porLeer),
      for (final t in temas)
        if (t.colecciones.any(aLaVista)) ...[
          _titulo(t.nombre),
          for (final s in t.colecciones)
            if (aLaVista(s)) _coleccion(t, s),
        ],
      if (sinEmpezar.isNotEmpty)
        ApartadoDesplegable(
          key: const ValueKey('biblioteca_sin_empezar'),
          titulo: l.bibliotecaSinEmpezar(sinEmpezar.length),
          abierto: _sinEmpezarAbierto,
          alPulsar: () =>
              setState(() => _sinEmpezarAbierto = !_sinEmpezarAbierto),
          cuerpo: _apiladas(sinEmpezar),
        ),
      if (otros.isNotEmpty)
        ApartadoDesplegable(
          key: const ValueKey('biblioteca_apagados'),
          titulo: l.bibliotecaApagados,
          abierto: _apagadosAbierto,
          alPulsar: () => setState(() => _apagadosAbierto = !_apagadosAbierto),
          cuerpo: _apiladas(otros),
        ),
    ];
  }

  Widget _apiladas(List<(TemaColeccion, Coleccion)> cuales) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, (t, s)) in cuales.indexed) ...[
        if (i > 0) const SizedBox(height: AppSpacing.lg),
        _contenido(t, s),
      ],
    ],
  );

  /// Un filtro, con la forma y los colores de la identidad: los de Material se los
  /// inventa.
  Widget _filtroChip({
    required String clave,
    required Widget etiqueta,
    required bool elegido,
    required VoidCallback alTocar,
    bool conMarca = true,
    String? tooltip,
  }) {
    final t = tokens(context);
    final id = identidad(context);
    return ChoiceChip(
      key: ValueKey(clave),
      showCheckmark: conMarca,
      checkmarkColor: t.text,
      tooltip: tooltip,
      label: etiqueta,
      selected: elegido,
      onSelected: (_) => alTocar(),
      selectedColor: Color.alphaBlend(
        t.primary.withValues(alpha: AppOpacidad.seleccion),
        t.bg,
      ),
      side: BorderSide(color: elegido ? t.primaryTrazo : t.aroVacio),
      shape: formaBotonIdentidad(id),
      labelStyle: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(color: elegido ? t.text : t.textMuted),
    );
  }

  /// Con un filtro, todo lo suyo que lo cumpla, también de lo apagado.
  List<Widget> _filtradas(List<TemaColeccion> temas) => [
    for (final t in temas)
      for (final s in t.colecciones)
        if (s.celdas.where(_cumple).toList() case final celdas
            when celdas.isNotEmpty)
          SuperficieIdentidad(
            elegible: true,
            child: _contenido(t, s, soloEstas: celdas),
          ),
  ];

  bool _cumple(Celda c) => switch (_filtro) {
    FiltroBiblioteca.todas => true,
    FiltroBiblioteca.porLeer => c.estado == EstadoCelda.porLeer,
    FiltroBiblioteca.leidas => c.estado == EstadoCelda.leida,
    FiltroBiblioteca.guardadas => c.guardada,
  };

  Widget _coleccion(TemaColeccion t, Coleccion s) =>
      SuperficieIdentidad(elegible: true, child: _contenido(t, s));

  Widget _contenido(TemaColeccion t, Coleccion s, {List<Celda>? soloEstas}) =>
      ColeccionSubtema(
        key: ValueKey('coleccion_${s.cuenta.id}'),
        tema: t,
        coleccion: s,
        soloEstas: soloEstas,
        alAbrir: _abrir,
        alTapada: (c) => unawaited(_tapada(c, s)),
        alVerLogro: (codigo) => unawaited(irALogro(context, codigo)),
      );

  /// La fila de las portadas que tiene por leer, la más reciente primero.
  Widget _filaPorLeer(AppLocalizations l, List<CeldaConTema> celdas) {
    final letra = MediaQuery.textScalerOf(context).scale(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titulo(l.bibliotecaPorLeer),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          key: const ValueKey('biblioteca_por_leer'),
          // Llega al borde de la pantalla: se ve que sigue.
          clipBehavior: Clip.none,
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, p) in celdas.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.ms),
                SizedBox(
                  width: 120 * letra.clamp(1.0, 1.5),
                  child: Stack(
                    children: [
                      CeldaPildora(
                        key: ValueKey('por_leer_${p.celda.id}'),
                        celda: p.celda,
                        tema: p.tema,
                        alTocar: () => _abrir(p.celda),
                      ),
                      // Sin el servidor no se puede quitar.
                      if (!_deCopia && !_provisional)
                        Positioned(top: 0, right: 0, child: _botonQuitar(l, p)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// La ✕ de una por leer: pequeña, pero con sitio para el dedo.
  Widget _botonQuitar(AppLocalizations l, CeldaConTema p) => IconButton(
    key: ValueKey('por_leer_quitar_${p.celda.id}'),
    tooltip: l.bibliotecaQuitar(p.celda.titulo),
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    alignment: Alignment.topRight,
    padding: const EdgeInsets.all(AppSpacing.sm),
    onPressed: _quitando.contains(p.celda.id)
        ? null
        : () => unawaited(_quitar(p.celda)),
    icon: Icon(
      LucideIcons.x,
      size: 16,
      color: sobreRama(colorDeRama(context, p.tema.color)),
    ),
  );

  Widget _titulo(String texto) => Semantics(
    header: true,
    child: Text(
      texto,
      style: Theme.of(
        context,
      ).textTheme.headlineSmall?.copyWith(color: tokens(context).text),
    ),
  );

  Widget _texto(String texto) => Text(
    texto,
    style: Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: tokens(context).textMuted),
  );

  /// Nada de lo que se busca, con lo que hacer.
  Widget _nada(AppLocalizations l) {
    if (_temaId != null) {
      return EstadoVacio(
        titulo: l.bibliotecaNadaTema,
        texto: l.bibliotecaNadaTemaTexto,
        textoAccion: l.bibliotecaTemas,
        alAccion: () => setState(() => _temaId = null),
      );
    }
    final (titulo, texto) = switch (_filtro) {
      FiltroBiblioteca.guardadas => (
        l.bibliotecaSinGuardadasTitulo,
        l.bibliotecaSinGuardadasTexto,
      ),
      FiltroBiblioteca.leidas => (
        l.bibliotecaSinLeidasTitulo,
        l.bibliotecaSinLeidasTexto,
      ),
      _ => (l.bibliotecaSinPorLeerTitulo, l.bibliotecaSinPorLeerTexto),
    };
    return EstadoVacio(
      titulo: titulo,
      texto: texto,
      textoAccion: l.bibliotecaIrMatch,
      alAccion: _aMatch,
    );
  }
}
