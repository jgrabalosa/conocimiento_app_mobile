import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/hoy.dart';
import '../models/pestana.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/brinco.dart';
import '../widgets/cartel_pildora.dart';
import '../widgets/error_carga.dart';
import '../widgets/nori_dice.dart';
import 'bandeja_screen.dart';
import 'cuarto_nori_screen.dart';
import 'pildora_screen.dart';
import 'ruta_screen.dart';

/// Hoy: el cuerpo de la pestaña (el shell pone el fondo y la barra).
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

  @override
  Widget build(BuildContext context) {
    final freno = hoy.bandeja.faltan > 0;
    final piezas = <Widget>[
      _nori(context),
      if (freno) _bandeja(context, freno),
      _pildora(context),
      if (!freno) _bandeja(context, freno),
      _racha(context),
      if (hoy.rutaEnCurso != null) _ruta(context, hoy.rutaEnCurso!),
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
    if (hoy.bandeja.faltan > 0) return l.hoySaludoFreno;
    if (hoy.motivo == MotivoHoy.faltaReto) return l.hoySaludoReto;
    if (hoy.bandeja.pendientes > 0) return l.hoySaludoRetos;
    if (hoy.siguiente == null) return l.hoySaludoNada;
    if (hoy.hechasHoy > 0) return l.hoySaludoHechas(hoy.hechasHoy);
    return l.hoySaludo;
  }

  Widget _nori(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return NoriDice(
      texto: _saludo(l),
      tamano: 72,
      estado: hoy.hechasHoy > 0 ? 'exultante' : 'feliz',
      etiquetaNori: l.perfilNori,
      alTocarNori: () => unawaited(_abrirNori(context)),
    );
  }

  Future<void> _abrirNori(BuildContext context) async {
    final id = await servicios.usuarioActual();
    if (id != null && context.mounted) {
      await abrirCuartoNori(context, usuarioId: id);
    }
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
    final motivo = hoy.motivo ?? MotivoHoy.nueva;
    final antetitulo = switch (motivo) {
      MotivoHoy.faltaReto => l.hoyMotivoReto,
      MotivoHoy.ruta => l.hoyMotivoRuta,
      MotivoHoy.cola => l.hoyMotivoCola,
      MotivoHoy.nueva => l.hoyMotivoNueva,
    };
    void abrir() => unawaited(abrirPildora(context, siguiente.id));
    return Column(
      key: const ValueKey('hoy_pildora'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          antetitulo,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: tokens(context).successText),
        ),
        const SizedBox(height: AppSpacing.sm),
        GestureDetector(
          excludeFromSemantics: true,
          onTap: abrir,
          child: CartelPildora(
            pildora: siguiente,
            portadaSvg: hoy.portadaSvg,
            conGancho: motivo != MotivoHoy.faltaReto,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ElevatedButton(
          key: const ValueKey('hoy_abrir'),
          onPressed: abrir,
          child: Text(
            motivo == MotivoHoy.faltaReto ? l.hoyContestar : l.hoyLeer,
          ),
        ),
      ],
    );
  }

  Widget _bandeja(BuildContext context, bool freno) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final pendientes = hoy.bandeja.pendientes;
    void abrir() => unawaited(abrirBandeja(context));
    return SuperficieIdentidad(
      key: const ValueKey('hoy_bandeja'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.bandejaTitulo, style: texto.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          if (pendientes == 0)
            Text(l.hoyBandejaVacia, style: texto.bodyMedium)
          else ...[
            Text(l.hoyBandeja(pendientes), style: texto.bodyMedium),
            if (freno) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(l.frenoTexto(hoy.bandeja.faltan), style: texto.bodyMedium),
            ],
            const SizedBox(height: AppSpacing.md),
            if (freno)
              ElevatedButton(
                key: const ValueKey('hoy_responder'),
                onPressed: abrir,
                child: Text(l.hoyResponder),
              )
            else
              OutlinedButton(
                key: const ValueKey('hoy_responder'),
                onPressed: abrir,
                child: Text(l.hoyResponder),
              ),
          ],
        ],
      ),
    );
  }

  Widget _racha(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final t = tokens(context);
    final racha = hoy.racha;
    final detalle = racha.hoyCuenta
        ? l.hoyRachaCuenta
        : racha.dias > 0
        ? l.hoyRachaFalta
        : l.hoyRachaCero;
    return SuperficieIdentidad(
      key: const ValueKey('hoy_racha'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Brinco(
                senal: subidas,
                child: Icon(
                  LucideIcons.flame,
                  color: racha.hoyCuenta ? t.points : t.textMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.hoyRacha(racha.dias), style: texto.titleMedium),
                    Text(detalle, style: texto.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          if (racha.protectores > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              key: const ValueKey('hoy_protectores'),
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(LucideIcons.shield, size: 16, color: t.success),
                Text(
                  l.hoyProtectores(racha.protectores),
                  style: texto.bodySmall,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _ruta(BuildContext context, RutaEnCurso ruta) {
    final l = AppLocalizations.of(context)!;
    final texto = Theme.of(context).textTheme;
    final t = tokens(context);
    return SuperficieIdentidad(
      key: const ValueKey('hoy_ruta'),
      onTap: () => unawaited(abrirRuta(context, ruta.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.route, size: 16, color: t.textMuted),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(l.hoyRuta, style: texto.bodySmall)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(ruta.titulo, style: texto.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          BarraProgreso(valor: ruta.total == 0 ? 0 : ruta.hechas / ruta.total),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l.hoyRutaProgreso(ruta.hechas, ruta.total),
            style: texto.bodySmall,
          ),
        ],
      ),
    );
  }
}
