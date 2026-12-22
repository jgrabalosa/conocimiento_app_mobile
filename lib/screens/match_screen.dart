import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';
import '../models/siguiente_match.dart';
import '../services/analytics_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/error_carga.dart';
import '../widgets/tarjeta_pildora.dart';
import 'para_leer_screen.dart';

/// Abre Match encima de lo que haya (de momento, desde Explorar).
Future<void> abrirMatch(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const MatchScreen()));

/// Match, en su pantalla propia.
///
/// Una portada y dos caminos: a la derecha, a «Para leer»; a la izquierda, no.
/// Decidir no abre la píldora ni gasta nada. La siguiente la sortea el
/// servidor, así que no se vuelve a pedir la que se está viendo.
class MatchScreen extends StatefulWidget {
  const MatchScreen({super.key});

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  ServiciosConocimiento? _servicios;

  /// Lo último que dio el servidor: con `pildora` a `null`, no quedan más.
  /// `null` mientras no se sabe (cargando o con error).
  SiguienteMatch? _actual;
  Object? _error;

  /// Cuántas hay en «Para leer»; `null` mientras no se sabe.
  int? _cuenta;

  /// Se manda una decisión: no hay otra tarjeta que tocar.
  bool _enviando = false;

  /// Una tarjeta nueva por intento: si vuelve la misma tras un fallo, la
  /// anterior ya «decidió» y no se movería.
  int _intento = 0;

  /// Cuentan las peticiones: solo la última pedida pinta lo que llega.
  int _vueltaTarjeta = 0;
  int _vueltaCuenta = 0;

  bool get _hayTarjeta => _actual?.pildora != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    s.cambios.addListener(_alCambiar);
    unawaited(_pedirTarjeta());
    unawaited(_pedirCuenta());
  }

  @override
  void dispose() {
    _servicios?.cambios.removeListener(_alCambiar);
    super.dispose();
  }

  /// Tapada por otra pantalla (Para leer) sigue oyendo: solo refresca la
  /// cuenta, y la tarjeta únicamente si no hay ninguna a la vista (no se pide
  /// otra: el servidor sortea y esta se quedaría sin sitio).
  void _alCambiar() {
    unawaited(_pedirCuenta());
    if (!_hayTarjeta && !_enviando) unawaited(_pedirTarjeta());
  }

  Future<void> _pedirTarjeta() async {
    final vuelta = ++_vueltaTarjeta;
    try {
      final nueva = await _servicios!.api.siguienteMatch();
      if (!mounted || vuelta != _vueltaTarjeta) return;
      setState(() {
        _actual = nueva;
        _error = null;
        _enviando = false;
        _intento++;
      });
    } catch (e) {
      if (!mounted || vuelta != _vueltaTarjeta) return;
      setState(() {
        _enviando = false;
        // Lo que ya se veía (el vacío) se queda; sin nada, el error.
        if (_actual == null) _error = e;
      });
    }
  }

  Future<void> _pedirCuenta() async {
    final vuelta = ++_vueltaCuenta;
    try {
      final cola = await _servicios!.api.cola();
      if (!mounted || vuelta != _vueltaCuenta) return;
      setState(() => _cuenta = cola.length);
    } catch (_) {
      // Se queda la de antes.
    }
  }

  void _reintentar() {
    setState(() => _error = null);
    unawaited(_pedirTarjeta());
  }

  /// Pasa a la siguiente: quita la actual y pide otra, con rueda.
  void _siguiente() {
    setState(() {
      _actual = null;
      _error = null;
    });
    unawaited(_pedirTarjeta());
  }

  Future<void> _paraLeer(PildoraResumen p) async {
    if (_enviando) return;
    unawaited(AnalyticsConocimiento.match('para_leer'));
    final s = _servicios!;
    final l = AppLocalizations.of(context)!;
    setState(() => _enviando = true);
    try {
      await s.api.ponerEnCola(p.id);
    } catch (e) {
      if (!mounted) return;
      // La misma tarjeta, nueva, y un aviso: no se pierde.
      setState(() {
        _enviando = false;
        _intento++;
      });
      MensajesError.enSnackBar(context, e, generico: l.matchErrorCola);
      return;
    }
    if (!mounted) return;
    // Con la tarjeta aún en `_actual`, el aviso solo refresca la cuenta.
    s.avisarCambio();
    _siguiente();
  }

  Future<void> _descartar(PildoraResumen p) async {
    if (_enviando) return;
    unawaited(AnalyticsConocimiento.match('no'));
    setState(() => _enviando = true);
    try {
      await _servicios!.api.descartar(p.id);
    } catch (_) {
      // Lo peor es que vuelva a salir otro día: se sigue sin decir nada.
    }
    if (!mounted) return;
    _siguiente();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final enBarra = _paraLeerEnBarra(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.matchTitulo),
        actions: [
          if (enBarra)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: _botonParaLeer(l),
            ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: FondoIdentidad()),
          SafeArea(child: _contenido(context, l, enBarra)),
        ],
      ),
    );
  }

  /// «Para leer · n» cabe en la barra con el título solo con ancho y letra
  /// normales; si no, va debajo.
  bool _paraLeerEnBarra(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 400 &&
      MediaQuery.textScalerOf(context).scale(1) <= 1.3;

  Widget _botonParaLeer(AppLocalizations l) {
    final cuenta = _cuenta;
    return OutlinedButton.icon(
      key: const ValueKey('match_para_leer'),
      onPressed: () => unawaited(abrirParaLeer(context)),
      icon: const Icon(LucideIcons.bookmark, size: 18),
      label: Text(cuenta == null ? l.paraLeerTitulo : l.matchParaLeer(cuenta)),
    );
  }

  Widget _contenido(BuildContext context, AppLocalizations l, bool enBarra) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!enBarra)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              0,
            ),
            child: Wrap(children: [_botonParaLeer(l)]),
          ),
        Expanded(child: _cuerpo(context, l)),
      ],
    );
  }

  Widget _cuerpo(BuildContext context, AppLocalizations l) {
    final actual = _actual;
    final p = actual?.pildora;
    if (p != null && !_enviando) {
      final tamano = MediaQuery.sizeOf(context);
      final conAviso =
          tamano.height >= 560 &&
          MediaQuery.textScalerOf(context).scale(1) <= 1.5;
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: TarjetaPildora(
                key: ValueKey('tarjeta_${p.id}_$_intento'),
                pildora: p,
                portadaSvg: actual?.portadaSvg,
                onMatch: () => unawaited(_paraLeer(p)),
                onDescartar: () => unawaited(_descartar(p)),
              ),
            ),
            if (conAviso) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l.matchDeslizar,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: tokens(context).textMuted,
                ),
              ),
            ],
          ],
        ),
      );
    }
    final error = _error;
    if (actual == null && error != null) {
      return ErrorCarga(error: error, onReintentar: _reintentar);
    }
    if (actual == null || _enviando) {
      return const Center(child: CircularProgressIndicator());
    }
    final cuenta = _cuenta ?? 0;
    return EstadoVacio(
      titulo: l.matchVacioTitulo,
      texto: l.matchVacioTexto,
      textoAccion: cuenta > 0 ? l.paraLeerTitulo : null,
      alAccion: cuenta > 0 ? () => unawaited(abrirParaLeer(context)) : null,
    );
  }
}
