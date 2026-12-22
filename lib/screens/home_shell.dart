import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../l10n/textos_conocimiento.dart';
import '../models/pestana.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/barras_sistema.dart';
import '../widgets/barra_navegacion.dart';
import 'biblioteca_screen.dart';
import 'explorar_screen.dart';
import 'hoy_screen.dart';
import 'menu_conocimiento.dart';
import 'pildora_screen.dart';

/// El armazón de la app: cuatro pestañas (Hoy, Nori, Explorar, Biblioteca) y
/// la barra de abajo, con «Menú» de quinto destino, que abre un panel y nunca
/// queda elegido. Cada pestaña se monta la primera vez que se visita y luego
/// sigue viva.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.abrirPrimera = false});

  /// Recién elegidas las ramas: abre la primera píldora sin pasar por Hoy.
  final bool abrirPrimera;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  PestanaConocimiento _pestana = PestanaConocimiento.hoy;
  final Set<PestanaConocimiento> _visitadas = {PestanaConocimiento.hoy};
  int _usuarioId = 0;
  bool _cargando = true;
  DateTime? _ultimoAtras;
  ServiciosConocimiento? _servicios;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    s.pestanaPedida.addListener(_atenderPedido);
    s.cuentaGuardada.addListener(_alGuardarCuenta);
    _pendientesAntes = s.colaLecturas.pendientes.value.length;
    s.colaLecturas.pendientes.addListener(_alCambiarPendientes);
    refrescoMascotaNotifier.addListener(_releerNori);
    // Al volver a la app, lo que esté guardado se intenta enviar y Nori y
    // lo puesto se vuelven a leer: pudieron cambiar desde otra app de Norday.
    _ciclo = AppLifecycleListener(
      onResume: () {
        unawaited(s.colaLecturas.procesar(forzar: true));
        _releerNori();
        if (_usuarioId > 0) unawaited(s.recargarIdentidad(_usuarioId));
      },
    );
    unawaited(_cargarUsuario());
  }

  @override
  void initState() {
    super.initState();
    CelebracionService.alVerLogros = _abrirLogros;
  }

  /// «Ver mis logros» de la celebración.
  void _abrirLogros() {
    if (!mounted) return;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LogrosScreen(usuarioId: _usuarioId),
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Otro shell pudo ponerse después: solo se suelta lo propio.
    if (CelebracionService.alVerLogros == _abrirLogros) {
      CelebracionService.alVerLogros = null;
    }
    refrescoMascotaNotifier.removeListener(_releerNori);
    _servicios?.pestanaPedida.removeListener(_atenderPedido);
    _servicios?.cuentaGuardada.removeListener(_alGuardarCuenta);
    _servicios?.colaLecturas.pendientes.removeListener(_alCambiarPendientes);
    _ciclo?.dispose();
    super.dispose();
  }

  AppLifecycleListener? _ciclo;
  int _pendientesAntes = 0;

  /// Si la cola envía algo, Hoy y las listas recargan.
  void _alCambiarPendientes() {
    final ahora = _servicios!.colaLecturas.pendientes.value.length;
    final menos = ahora < _pendientesAntes;
    _pendientesAntes = ahora;
    if (!menos) return;
    _servicios!.avisarCambio();
    solicitarRefrescoMascota();
  }

  /// Lo piden la píldora, los retos y la cola al cobrar: la XP puede haberle
  /// hecho crecer.
  void _releerNori() {
    if (_usuarioId > 0) unawaited(_servicios!.cargarMascota(_usuarioId));
  }

  void _alGuardarCuenta() => unawaited(_cargarUsuario());

  Future<void> _cargarUsuario() async {
    final s = _servicios!;
    // Antes del primer `await`, y el cambio antes de mirar `mounted`: al
    // juntar un invitado con una cuenta el core quita todas las pantallas, y si
    // este shell se sale antes, sus lecturas se quedarían sin dueño.
    final viejo = _usuarioId;
    final id = await s.usuarioActual() ?? 0;
    if (viejo > 0 && id > 0 && id != viejo) {
      await s.colaLecturas.cambiarDueno(de: viejo, a: id);
    }
    if (!mounted) return;
    setState(() {
      _usuarioId = id;
      _cargando = false;
    });
    if (id > 0) {
      unawaited(_prepararNori(id));
      unawaited(s.colaLecturas.procesar(forzar: true));
    }
    _atenderPedido();
    if (widget.abrirPrimera && !_primeraPedida) {
      _primeraPedida = true;
      unawaited(_abrirPrimera());
    }
  }

  /// De quién se ha pedido ya el arte del cuarto.
  int _cuartoPrecargado = 0;

  /// Lee a Nori y, sabida su fase, baja el arte de su cuarto (como Habits).
  Future<void> _prepararNori(int id) async {
    final s = _servicios!;
    await s.cargarMascota(id);
    if (!mounted || _cuartoPrecargado == id) return;
    _cuartoPrecargado = id;
    await s.precargarCuarto(context, id);
  }

  bool _primeraPedida = false;

  Future<void> _abrirPrimera() async {
    try {
      final primera = (await _servicios!.api.hoy()).siguiente;
      if (primera != null && mounted) await abrirPildora(context, primera.id);
    } catch (_) {
      // Sin red se queda en Hoy, que ya enseña su error.
    }
  }

  /// Alguien pide una pestaña, quizá desde una pantalla de encima: se cierra
  /// todo hasta este shell y se va a ella.
  void _atenderPedido() {
    final s = _servicios!;
    final pedida = s.pestanaPedida.value;
    if (pedida == null || !mounted || _cargando) return;
    s.soltarPestanaPedida();
    final propia = ModalRoute.of(context);
    Navigator.of(context).popUntil((r) => r == propia || r.isFirst);
    _irA(pedida);
  }

  void _irA(PestanaConocimiento p) => setState(() {
    _pestana = p;
    _visitadas.add(p);
    // Al irse de Nori, el cuarto cierra su hoja solo; la barra vuelve ya.
    if (p != PestanaConocimiento.nori) _hojaAbierta = false;
  });

  /// Atrás: con una hoja del cuarto abierta la cierra ella misma; desde otra
  /// pestaña, a Hoy; en Hoy, dos veces seguidas para salir.
  void _manejarAtras() {
    if (_hojaAbierta || _hojaCerradaAhora) return;
    if (_pestana != PestanaConocimiento.hoy) {
      _irA(PestanaConocimiento.hoy);
      return;
    }
    final ahora = _servicios!.ahora();
    final ultimo = _ultimoAtras;
    if (ultimo != null &&
        ahora.difference(ultimo) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _ultimoAtras = ahora;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.shellPulsaAtras),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Hay una hoja del cuarto de Nori abierta (la despensa, el armario...).
  bool _hojaAbierta = false;

  /// La hoja acaba de cerrarse con este mismo «Atrás»: el shell no debe
  /// llevar además a Hoy.
  bool _hojaCerradaAhora = false;

  bool get _sinPestanas => _hojaAbierta && _pestana == PestanaConocimiento.nori;

  void _alCambiarHoja(bool abierta) {
    if (!mounted) return;
    if (!abierta && _hojaAbierta) {
      _hojaCerradaAhora = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _hojaCerradaAhora = false;
      });
    }
    setState(() => _hojaAbierta = abierta);
  }

  /// Los tres botones de abajo cuentan con la barra: se mide la real.
  final GlobalKey _claveBarra = GlobalKey();
  bool _menuAbierto = false;

  Future<void> _abrirMenu() async {
    if (_menuAbierto || _usuarioId <= 0) return;
    _menuAbierto = true;
    try {
      final alto =
          (_claveBarra.currentContext?.findRenderObject() as RenderBox?)
              ?.size
              .height ??
          MediaQuery.paddingOf(context).bottom + 80;
      await abrirMenuConocimiento(
        context,
        usuarioId: _usuarioId,
        alturaBarra: alto,
      );
    } finally {
      _menuAbierto = false;
    }
  }

  Widget _pantalla(PestanaConocimiento p, {required bool activa}) {
    final clave = ValueKey('${p.name}_$_usuarioId');
    return switch (p) {
      PestanaConocimiento.hoy => HoyScreen(key: clave, activa: activa),
      PestanaConocimiento.nori => _nori(clave, activa),
      PestanaConocimiento.explorar => ExplorarScreen(
        key: clave,
        activa: activa,
      ),
      PestanaConocimiento.biblioteca => BibliotecaScreen(
        key: clave,
        activa: activa,
      ),
    };
  }

  Widget _nori(Key clave, bool activa) {
    final t = AppLocalizations.of(context)!;
    return MascotaScreen(
      key: clave,
      usuarioId: _usuarioId,
      embebida: true,
      activa: activa,
      disenoZona: true,
      alCambiarHojaAbierta: _alCambiarHoja,
      ayudaAnimo: AyudaCampo(
        texto: t.mascotaAyudaAnimo,
        etiquetaSemantica: t.mascotaAyudaAnimoEtiqueta,
        superindice: true,
      ),
      ayudaXp: AyudaCampo(
        texto: t.mascotaAyudaXp,
        etiquetaSemantica: t.mascotaAyudaXpEtiqueta,
        superindice: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sinPestanas = _sinPestanas;
    final enNori = _pestana == PestanaConocimiento.nori;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (hecho, _) {
        if (!hecho) _manejarAtras();
      },
      child: Scaffold(
        extendBody: sinPestanas,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Positioned.fill(child: FondoIdentidad()),
            // El techo del cuarto es crema: detrás de la hora, ese color y los
            // iconos oscuros.
            if (enNori)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: MediaQuery.paddingOf(context).top,
                child: const ColoredBox(color: PaletaCuarto.techo),
              ),
            SafeArea(
              bottom: !sinPestanas,
              child: _cargando
                  ? const Center(child: CircularProgressIndicator())
                  : IndexedStack(
                      index: _pestana.index,
                      sizing: StackFit.expand,
                      children: [
                        for (final p in PestanaConocimiento.values)
                          TickerMode(
                            key: ValueKey('pestana_${p.name}'),
                            enabled: p == _pestana,
                            child: _visitadas.contains(p)
                                ? _pantalla(p, activa: p == _pestana)
                                : const SizedBox.shrink(),
                          ),
                      ],
                    ),
            ),
            if (enNori) const FranjaBarraEstado(fondo: PaletaCuarto.techo),
          ],
        ),
        bottomNavigationBar: _barraEscondible(
          sinPestanas: sinPestanas,
          barra: _barra(context),
        ),
      ),
    );
  }

  Widget _barraEscondible({required bool sinPestanas, required Widget barra}) {
    // Escondida deja el hueco de la barra del sistema: con un 0, el Scaffold le
    // quita ese margen a la pantalla y la hoja de Nori se mete debajo de los
    // botones de Android.
    final sistema = MediaQuery.paddingOf(context).bottom;
    final oculta = SizedBox(width: double.infinity, height: sistema);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return sinPestanas ? oculta : barra;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: sinPestanas ? 0 : 1),
      duration: AppMovimiento.corto,
      curve: AppMovimiento.curva,
      builder: (context, visible, _) {
        if (visible == 0) return oculta;
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: sistema),
          child: ExcludeSemantics(
            excluding: sinPestanas,
            child: IgnorePointer(
              ignoring: sinPestanas,
              child: ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: visible,
                  child: barra,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Las cinco etiquetas caben a 320 de ancho: la letra crece lo que deja el
  /// hueco de cada una (con el tope de Material, 1,3), y si no, se partían.
  Widget _barra(BuildContext context) {
    final hueco =
        MediaQuery.sizeOf(context).width / pestanasConocimiento.length;
    final texto = Theme.of(context).textTheme;
    return KeyedSubtree(
      key: _claveBarra,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: (hueco / 66).clamp(1.0, 1.3),
        child: NavigationBarTheme(
          data: barraNavegacionIdentidad(
            identidad(context),
            tokens(context),
            texto.labelMedium,
            pesoElegida: texto.titleMedium?.fontWeight,
          ),
          // El nombre de Nori en la barra se repinta al cambiar.
          child: ValueListenableBuilder<String?>(
            valueListenable: nombreMascotaNotifier,
            builder: (context, _, _) => NavigationBar(
              selectedIndex: _pestana.index,
              onDestinationSelected: (i) {
                if (i == PestanaConocimiento.values.length) {
                  unawaited(_abrirMenu());
                } else {
                  _irA(PestanaConocimiento.values[i]);
                }
              },
              destinations: [
                for (final p in pestanasConocimiento)
                  NavigationDestination(
                    icon: Icon(p.icono),
                    label: p.texto(context),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
