import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/premio.dart';
import '../models/reto.dart';
import '../services/ajustes_lectura.dart';
import '../services/logros_por_celebrar.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/barras_sistema.dart';
import '../theme/letra_lectura.dart';
import '../theme/papel.dart';
import '../widgets/con_mas.dart';
import '../widgets/error_carga.dart';
import '../widgets/nori_dice.dart';
import '../widgets/tarjeta_reto.dart';

/// Abre la bandeja: los retos que hoy toca repasar, uno detrás de otro.
Future<void> abrirBandeja(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const BandejaScreen()));

/// Los retos de hoy, hasta los que dé el servidor, y un resumen al acabar.
/// Lo contestado ya está en el servidor: se puede salir a mitad.
class BandejaScreen extends StatefulWidget {
  const BandejaScreen({super.key});

  @override
  State<BandejaScreen> createState() => _BandejaScreenState();
}

class _BandejaScreenState extends State<BandejaScreen> {
  ServiciosConocimiento? _servicios;

  /// Cómo se lee (lo elegido en «Aa»): el papel sobre el que se contesta y el
  /// tamaño de la letra.
  AjustesLectura get _lectura => _servicios!.lectura.value;
  TokensContextuales get _papel => papelDe(_lectura.papel);

  /// Los logros de todos los retos, juntos hasta el resumen.
  late final LogrosPorCelebrar _logros;
  bool _cargando = true;
  Object? _error;
  List<Reto> _retos = const [];
  int _indice = 0;

  /// Las respuestas de esta vuelta. Un reto que resultó ya contestado no
  /// está.
  List<RespuestaReto> _respuestas = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    _servicios = AmbitoConocimiento.de(context);
    _logros = LogrosPorCelebrar(_servicios!.celebrar);
    unawaited(_cargar());
  }

  @override
  void dispose() {
    _logros.cerrar();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final b = await _servicios!.api.bandeja();
      if (!mounted) return;
      setState(() {
        _retos = b.retos;
        _indice = 0;
        _respuestas = const [];
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _cargando = false;
      });
    }
  }

  void _siguiente() {
    setState(() => _indice++);
    // Al pasar del último reto sale el resumen: se celebra con él debajo.
    if (_indice >= _retos.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _logros.celebrar();
      });
    }
  }

  /// Días de calendario desde [leida] hasta hoy.
  String? _hace(AppLocalizations l, DateTime? leida) {
    if (leida == null) return null;
    final ahora = _servicios!.ahora().toLocal();
    final dias = DateTime.utc(
      ahora.year,
      ahora.month,
      ahora.day,
    ).difference(DateTime.utc(leida.year, leida.month, leida.day)).inDays;
    if (dias <= 0) return l.hoyMismo;
    if (dias == 1) return l.ayer;
    return l.haceDias(dias);
  }

  static bool _sinRed(Object e) =>
      e is ApiException &&
      (e.tipo == TipoErrorApi.sinConexion || e.tipo == TipoErrorApi.timeout);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    // Mientras se contesta, todo en papel; el resumen, el freno y los errores,
    // con el fondo de la identidad.
    final contestando = !_cargando && _error == null && _indice < _retos.length;
    final pantalla = Scaffold(
      appBar: AppBar(title: Text(l.bandejaTitulo)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (!contestando) const Positioned.fill(child: FondoIdentidad()),
          SafeArea(child: _cuerpo(l)),
        ],
      ),
    );
    if (!contestando) return pantalla;
    return BarrasSistema(
      arriba: _papel.bg,
      abajo: _papel.bg,
      child: HojaPapel(papel: _papel, factor: _lectura.factor, child: pantalla),
    );
  }

  Widget _cuerpo(AppLocalizations l) {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    final e = _error;
    if (e != null) {
      if (_sinRed(e)) {
        return EstadoVacio(
          titulo: l.bandejaSinRedTitulo,
          texto: l.bandejaSinRedTexto,
          textoAccion: l.errorReintentar,
          alAccion: _cargar,
        );
      }
      return ErrorCarga(error: e, onReintentar: _cargar);
    }
    if (_retos.isEmpty) return _vacia(l);
    if (_indice >= _retos.length) return _resumen(l);
    return _reto(l);
  }

  Widget _vacia(AppLocalizations l) =>
      EstadoVacio(titulo: l.bandejaVaciaTitulo, texto: l.bandejaVaciaTexto);

  Widget _reto(AppLocalizations l) {
    final t = _papel;
    final letra = Theme.of(context).textTheme;
    final reto = _retos[_indice];
    final ultimo = _indice == _retos.length - 1;
    final titulo = reto.pildoraTitulo;
    final hace = _hace(l, reto.leidaEl);
    final origen = titulo != null && hace != null
        ? l.bandejaOrigen(titulo, hace)
        : titulo ?? hace;
    // Uno por reto: el siguiente empieza arriba.
    return ConMas(
      key: ValueKey('bandeja_reto_$_indice'),
      arriba: true,
      hijo: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.bandejaProgreso(_indice + 1, _retos.length),
            style: letra.labelLarge?.copyWith(color: t.text),
          ),
          const SizedBox(height: AppSpacing.xs),
          BarraProgreso(valor: _indice / _retos.length),
          if (origen != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              origen,
              style: LetraLectura(t.textMuted, factor: _lectura.factor).nota,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          TarjetaReto(
            key: ValueKey('reto_${reto.id}'),
            reto: reto,
            textoContinuar: ultimo ? l.bandejaTerminar : l.bandejaSiguiente,
            alContinuar: _siguiente,
            alResponder: (r) => _respuestas = [..._respuestas, r],
            alGanarLogros: _logros.anotar,
          ),
        ],
      ),
    );
  }

  Widget _resumen(AppLocalizations l) {
    final total = _respuestas.length;
    if (total == 0) return _vacia(l);
    final aciertos = _respuestas.where((r) => r.acierto).length;
    final ganado = _respuestas.fold(const Premio(), (a, r) => a + r.premio);
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        key: const ValueKey('bandeja_resumen'),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: NoriDice(
            texto: aciertos == total
                ? l.bandejaResumenPleno
                : l.bandejaResumen(aciertos, total),
            estado: aciertos > 0 ? 'exultante' : 'feliz',
            tamano: 160,
            debajo: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!ganado.vacio) ...[
                  Center(
                    child: LineaGanado(
                      monedas: ganado.monedas,
                      xp: ganado.xp,
                      estilo: letra.titleMedium?.copyWith(color: t.pointsText),
                      ladoMoneda: 20,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                ElevatedButton(
                  key: const ValueKey('bandeja_listo'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.pildoraListo),
                ),
                if (_respuestas.last.pendientes > 0)
                  TextButton(
                    key: const ValueKey('bandeja_seguir'),
                    onPressed: _cargar,
                    child: Text(l.bandejaSeguir),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
