import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/hoy.dart';
import '../models/pestana.dart';
import '../services/estado_nori.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/color_rama.dart';
import '../widgets/barra_avance.dart';
import '../widgets/brinco.dart';
import '../widgets/cartel_pildora.dart';
import '../widgets/dibujo_portada.dart';
import '../widgets/error_carga.dart';
import '../widgets/nori_dice.dart';
import 'bandeja_screen.dart';
import 'pildora_screen.dart';

/// Hoy: el cuerpo de la pestaña (el shell pone el fondo y la barra). Una sola
/// cosa grande y un botón; lo demás, pequeño o fuera.
class HoyScreen extends StatefulWidget {
  const HoyScreen({super.key, required this.activa});

  /// Si es la pestaña que se ve.
  final bool activa;

  @override
  State<HoyScreen> createState() => _HoyScreenState();
}

class _HoyScreenState extends State<HoyScreen> {
  ServiciosConocimiento? _servicios;
  AppLifecycleListener? _ciclo;
  Hoy? _hoy;
  Object? _error;

  /// Cuenta las peticiones: solo la última pedida pinta lo que llega.
  int _vuelta = 0;

  /// Cuántas veces ha subido la racha desde que se abrió la pantalla.
  int _subidas = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    s.cambios.addListener(_alCambiar);
    _ciclo = AppLifecycleListener(onResume: _alVolver);
    unawaited(_pedir());
  }

  @override
  void didUpdateWidget(HoyScreen viejo) {
    super.didUpdateWidget(viejo);
    if (!viejo.activa && widget.activa) unawaited(_pedir());
  }

  @override
  void dispose() {
    _servicios?.cambios.removeListener(_alCambiar);
    _ciclo?.dispose();
    super.dispose();
  }

  void _alCambiar() {
    if (widget.activa) unawaited(_pedir());
  }

  void _alVolver() {
    if (widget.activa) unawaited(_pedir());
  }

  /// Pide Hoy. Devuelve el fallo, si lo hubo y esta petición sigue siendo la
  /// última; si falla y ya había datos, estos se quedan.
  Future<Object?> _pedir() async {
    final vuelta = ++_vuelta;
    try {
      final nuevo = await _servicios!.api.hoy();
      if (!mounted || vuelta != _vuelta) return null;
      final antes = _hoy;
      setState(() {
        // Solo cuenta lo que sube respecto a lo que ya se estaba viendo.
        if (antes != null && nuevo.racha.dias > antes.racha.dias) _subidas++;
        _hoy = nuevo;
        _error = null;
      });
      return null;
    } catch (e) {
      if (!mounted || vuelta != _vuelta) return null;
      if (_hoy == null) setState(() => _error = e);
      return e;
    }
  }

  void _reintentar() {
    setState(() => _error = null);
    unawaited(_pedir());
  }

  Future<void> _tirar() async {
    final error = await _pedir();
    if (error != null && mounted) MensajesError.enSnackBar(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final hoy = _hoy;
    if (hoy == null) {
      final error = _error;
      if (error == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return ErrorCarga(error: error, onReintentar: _reintentar);
    }
    return RefreshIndicator(
      onRefresh: _tirar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _Contenido(
                hoy: hoy,
                servicios: _servicios!,
                subidas: _subidas,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.hoy,
    required this.servicios,
    required this.subidas,
  });

  final Hoy hoy;
  final ServiciosConocimiento servicios;

  /// Señal del brinco de la llama.
  final int subidas;

  bool get _conRetos => hoy.bandeja.pendientes > 0;
  bool get _freno => hoy.bandeja.faltan > 0;
  MotivoHoy get _motivo => hoy.motivo ?? MotivoHoy.nueva;

  /// La ruta que la píldora siguiente continúa, si es la que se lleva en curso.
  RutaEnCurso? get _rutaDeLaSiguiente {
    final ruta = hoy.rutaEnCurso;
    if (ruta == null || _motivo != MotivoHoy.ruta) return null;
    return hoy.siguiente?.ruta?.id == ruta.id ? ruta : null;
  }

  /// El primer día: nada hecho, ni racha, y la píldora es una nueva.
  bool get _primerDia =>
      hoy.racha.dias == 0 && hoy.hechasHoy == 0 && _motivo == MotivoHoy.nueva;

  @override
  Widget build(BuildContext context) {
    final grande = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final piezas = <Widget>[
      _cabecera(context),
      _nori(context, grande),
      if (_conRetos) _retos(context) else _pildora(context),
      ..._despues(context),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < piezas.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          piezas[i],
        ],
      ],
    );
  }

  String _saludo(AppLocalizations l) {
    if (hoy.racha.protegidaAyer && hoy.hechasHoy == 0) {
      return l.hoySaludoProtegida;
    }
    if (_freno) return l.hoySaludoFreno;
    if (_conRetos) return l.hoySaludoRetos;
    if (hoy.motivo == MotivoHoy.faltaReto) return l.hoySaludoReto;
    if (hoy.siguiente == null) return l.hoySaludoNada;
    if (_primerDia) return l.hoySaludoPrimero;
    if (hoy.hechasHoy > 0) return l.hoySaludoHechas(hoy.hechasHoy);
    if (_motivo == MotivoHoy.ruta) return l.hoySaludoRuta;
    return l.hoySaludo;
  }

  // ---- Cabecera y racha ----

  Widget _cabecera(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              l.navHoy,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
        ),
        if (hoy.racha.dias > 0) _racha(context),
      ],
    );
  }

  Widget _racha(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final t = tokens(context);
    final racha = hoy.racha;
    final etiqueta = [
      l.hoyRacha(racha.dias),
      if (racha.protectores > 0) l.hoyProtectores(racha.protectores),
    ].join('. ');
    return Semantics(
      container: true,
      button: true,
      label: etiqueta,
      excludeSemantics: true,
      onTap: () => unawaited(_abrirRacha(context)),
      child: InkWell(
        key: const ValueKey('hoy_racha'),
        borderRadius: BorderRadius.circular(AppRadius.capsula),
        onTap: () => unawaited(_abrirRacha(context)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Brinco(
                  senal: subidas,
                  child: Icon(
                    LucideIcons.flame,
                    color: racha.hoyCuenta ? t.points : t.textMuted,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(l.hoyRachaCorta(racha.dias), style: texto.titleMedium),
                if (racha.protectores > 0) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Icon(LucideIcons.shield, size: 16, color: t.success),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _abrirRacha(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final racha = hoy.racha;
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final texto = Theme.of(context).textTheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.hoyRacha(racha.dias), style: texto.titleLarge),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  racha.hoyCuenta ? l.hoyRachaCuenta : l.hoyRachaFalta,
                  style: texto.bodyMedium,
                ),
                if (racha.protectores > 0) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    key: const ValueKey('hoy_protectores'),
                    children: [
                      Icon(
                        LucideIcons.shield,
                        size: 16,
                        color: tokens(context).success,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l.hoyProtectores(racha.protectores),
                          style: texto.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ---- Nori ----

  Widget _nori(BuildContext context, bool grande) {
    final l = AppLocalizations.of(context)!;
    return ValueListenableBuilder<String?>(
      valueListenable: estadoNoriNotifier,
      builder: (context, cara, _) => NoriDice(
        texto: _saludo(l),
        tamano: 96,
        enFila: !grande,
        estado: hoy.hechasHoy > 0 ? 'exultante' : (cara ?? 'feliz'),
        etiquetaNori: l.perfilNori,
        alTocarNori: () => servicios.pedirPestana(PestanaConocimiento.nori),
      ),
    );
  }

  // ---- La cosa grande ----

  Widget _retos(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final primero = hoy.bandeja.primero;
    final n = hoy.bandeja.pendientes;
    final Color? tinta;
    Color? rama;
    if (primero != null) {
      rama = colorDeRama(context, primero.rama?.color);
      tinta = sobreRama(rama);
    } else {
      tinta = null;
    }
    final titulo = n == 1 ? primero?.titulo : null;
    final contenido = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (primero != null && rama != null) ...[
          Center(
            child: ExcludeSemantics(
              child: DibujoPortada(
                svg: primero.portadaSvg,
                rama: rama,
                codigoRama: primero.rama?.codigo,
                alto: 104,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(l.hoyRetosDe, style: texto.labelLarge?.copyWith(color: tinta)),
        Semantics(
          header: true,
          child: Text(
            l.hoyRetos(n),
            style: texto.headlineLarge?.copyWith(color: tinta),
          ),
        ),
        if (titulo != null && titulo.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(titulo, style: texto.titleMedium?.copyWith(color: tinta)),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(l.hoyRetosNota, style: texto.bodyMedium?.copyWith(color: tinta)),
      ],
    );
    final Widget tarjeta;
    if (rama == null) {
      tarjeta = SuperficieIdentidad(
        key: const ValueKey('hoy_bandeja'),
        protagonista: true,
        child: contenido,
      );
    } else {
      final id = identidad(context);
      final forma = formaIdentidad(id, radio: id.radioHero);
      tarjeta = DecoratedBox(
        key: const ValueKey('hoy_bandeja'),
        decoration: ShapeDecoration(color: rama, shape: forma),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: contenido,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tarjeta,
        const SizedBox(height: AppSpacing.md),
        ElevatedButton(
          key: const ValueKey('hoy_responder'),
          onPressed: () => unawaited(abrirBandeja(context)),
          child: Text(l.hoyContestarRetos),
        ),
      ],
    );
  }

  Widget _pildora(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final siguiente = hoy.siguiente;
    if (siguiente == null) {
      return SuperficieIdentidad(
        key: const ValueKey('hoy_pildora'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.hoyNadaTitulo,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(l.hoyNadaTexto, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              key: const ValueKey('hoy_explorar'),
              onPressed: () =>
                  servicios.pedirPestana(PestanaConocimiento.explorar),
              child: Text(l.hoyIrExplorar),
            ),
          ],
        ),
      );
    }
    final motivo = _motivo;
    final textoBoton = motivo == MotivoHoy.faltaReto
        ? l.hoyContestar
        : _primerDia
        ? l.hoyEmpezar
        : l.hoyLeer;
    void abrir() => unawaited(abrirPildora(context, siguiente.id));
    final ruta = _rutaDeLaSiguiente;
    return Column(
      key: const ValueKey('hoy_pildora'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          excludeFromSemantics: true,
          onTap: abrir,
          child: CartelPildora(
            pildora: siguiente,
            portadaSvg: hoy.portadaSvg,
            conGancho: motivo != MotivoHoy.faltaReto,
            pie: ruta == null ? null : _avanceRuta(context, ruta),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ElevatedButton(
          key: const ValueKey('hoy_abrir'),
          onPressed: abrir,
          child: Text(textoBoton),
        ),
      ],
    );
  }

  /// El avance de la ruta, dentro del cartel y en su tinta.
  Widget _avanceRuta(BuildContext context, RutaEnCurso ruta) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final tinta = sobreRama(colorDeRama(context, hoy.siguiente?.rama?.color));
    return Column(
      key: const ValueKey('hoy_ruta'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                ruta.titulo,
                style: texto.labelLarge?.copyWith(color: tinta),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              l.hoyRutaProgreso(ruta.hechas, ruta.total),
              style: texto.labelLarge?.copyWith(color: tinta),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        BarraAvance(hechas: ruta.hechas, total: ruta.total, tinta: tinta),
      ],
    );
  }

  // ---- Y después ----

  List<Widget> _despues(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final siguiente = hoy.siguiente;
    if (!_conRetos || siguiente == null) return const [];
    if (_freno) {
      return [
        Text(
          l.frenoTexto(hoy.bandeja.faltan),
          key: const ValueKey('hoy_freno'),
          style: texto.bodyMedium,
        ),
      ];
    }
    final rama = colorDeRama(context, siguiente.rama?.color);
    final rotulo = [
      ?siguiente.rama?.nombre,
      l.pildoraMinutos(siguiente.minutos),
    ].join(' · ');
    return [
      Column(
        key: const ValueKey('hoy_despues'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.hoyDespues, style: texto.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          SuperficieIdentidad(
            onTap: () => unawaited(abrirPildora(context, siguiente.id)),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 48,
                    child: DibujoPortada(
                      svg: hoy.portadaSvg,
                      rama: rama,
                      codigoRama: siguiente.rama?.codigo,
                      alto: 48,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(siguiente.titulo, style: texto.titleMedium),
                      Text(rotulo, style: texto.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ];
  }
}
