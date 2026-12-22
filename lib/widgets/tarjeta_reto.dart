import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/reto.dart';
import '../services/api_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import 'brinco.dart';
import 'opcion_respuesta.dart';

/// Un reto: el enunciado, las opciones en otro orden cada vez y, al
/// comprobar, la corrección del servidor. La usan el final de la píldora y la
/// bandeja. No hace scroll: va dentro de uno. Lo ganado no sale aquí: lo suma
/// y lo enseña quien la monta, al acabar.
class TarjetaReto extends StatefulWidget {
  const TarjetaReto({
    super.key,
    required this.reto,
    required this.textoContinuar,
    required this.alContinuar,
    this.alResponder,
    this.alGanarLogros,
    this.alDejarlo,
  });

  final Reto reto;

  /// El botón que sale ya contestado («Listo», «Siguiente reto»).
  final String textoContinuar;
  final VoidCallback alContinuar;

  /// La corrección ha llegado.
  final ValueChanged<RespuestaReto>? alResponder;

  /// Los logros que da la respuesta, también si la pantalla ya se cerró. No se
  /// celebran aquí: lo hace quien la monta, al acabar.
  final ValueChanged<List<String>>? alGanarLogros;

  /// Con él, mientras no se conteste sale «Dejarlo para luego».
  final VoidCallback? alDejarlo;

  @override
  State<TarjetaReto> createState() => _TarjetaRetoState();
}

class _TarjetaRetoState extends State<TarjetaReto> {
  /// Los índices originales, en el orden en que se pintan.
  List<int>? _orden;

  /// La opción marcada, por su índice original.
  int? _elegida;

  /// La clave del envío. Con ella puesta la elección no se puede cambiar: el
  /// servidor pudo recibir la respuesta aunque aquí fallara.
  String? _clave;
  bool _enviando = false;
  Object? _error;
  bool _yaContestado = false;
  RespuestaReto? _respuesta;

  ServiciosConocimiento get _servicios => AmbitoConocimiento.de(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_orden != null) return;
    final indices = List<int>.generate(widget.reto.opciones.length, (i) => i);
    _servicios.barajar(indices);
    _orden = indices;
  }

  Future<void> _comprobar() async {
    final elegida = _elegida;
    // Una sola vez: ni mientras va ni con la respuesta ya aquí.
    if (elegida == null || _enviando) return;
    if (_respuesta != null || _yaContestado) return;
    final s = _servicios;
    final clave = _clave ??= s.nuevaClave();
    final alGanarLogros = widget.alGanarLogros;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final r = await s.api.responder(
        widget.reto.id,
        clave: clave,
        opcion: elegida,
      );
      s.avisarCambio();
      solicitarRefrescoMascota();
      // Antes de mirar `mounted`: la pantalla puede haberse cerrado ya.
      if (r.premio.logros.isNotEmpty) alGanarLogros?.call(r.premio.logros);
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _respuesta = r;
      });
      widget.alResponder?.call(r);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        if (e is ErrorConocimiento && e.motivo == MotivoError.retoNoPendiente) {
          _yaContestado = true;
        } else {
          _error = e;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final texto = Theme.of(context).textTheme;
    final r = _respuesta;
    final acabado = r != null || _yaContestado;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.reto.enunciado,
            style: texto.headlineMedium?.copyWith(color: t.text),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final i in _orden!) ...[
          Brinco(
            senal: r != null && r.acierto && i == r.correcta ? 1 : 0,
            crece: 1.04,
            alSaltar: () => unawaited(HapticFeedback.lightImpact()),
            child: OpcionRespuesta(
              key: ValueKey('reto_opcion_$i'),
              texto: widget.reto.opciones[i],
              nota: _nota(l, i),
              estado: _estadoDe(i),
              alPulsar: _clave == null && !acabado
                  ? () => setState(() => _elegida = i)
                  : null,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.sm),
        if (r != null)
          _correccion(l, t, texto, r)
        else if (_yaContestado)
          Text(
            l.retoYaContestado,
            style: texto.bodyMedium?.copyWith(color: t.text),
          )
        else if (_error != null)
          Text(
            _sinRed(_error!)
                ? l.retoSinRed
                : MensajesError.de(
                    context,
                    _error!,
                    generico: l.retoErrorResponder,
                  ),
            style: texto.bodyMedium?.copyWith(color: t.text),
          ),
        const SizedBox(height: AppSpacing.md),
        if (acabado)
          ElevatedButton(
            key: const ValueKey('reto_continuar'),
            onPressed: widget.alContinuar,
            child: Text(widget.textoContinuar),
          )
        else ...[
          ElevatedButton(
            key: ValueKey(
              _error == null ? 'reto_comprobar' : 'reto_reintentar',
            ),
            onPressed: _elegida == null || _enviando ? null : _comprobar,
            child: _enviando
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_error == null ? l.retoComprobar : l.retoReintentar),
          ),
          if (widget.alDejarlo != null)
            TextButton(
              key: const ValueKey('reto_dejarlo'),
              onPressed: _enviando ? null : widget.alDejarlo,
              child: Text(l.retoDejarlo),
            ),
        ],
      ],
    );
  }

  static bool _sinRed(Object e) =>
      e is ApiException &&
      (e.tipo == TipoErrorApi.sinConexion || e.tipo == TipoErrorApi.timeout);

  EstadoOpcion _estadoDe(int i) {
    final r = _respuesta;
    if (r == null) {
      return i == _elegida ? EstadoOpcion.elegida : EstadoOpcion.normal;
    }
    if (i == r.correcta) return EstadoOpcion.correcta;
    return i == _elegida ? EstadoOpcion.fallada : EstadoOpcion.apagada;
  }

  /// No solo con color: la correcta y la suya, también con palabras.
  String? _nota(AppLocalizations l, int i) {
    final r = _respuesta;
    if (r == null) return null;
    if (i == r.correcta) return l.retoCorrecta;
    return i == _elegida ? l.retoTuRespuesta : null;
  }

  Widget _correccion(
    AppLocalizations l,
    TokensContextuales t,
    TextTheme texto,
    RespuestaReto r,
  ) {
    final explicacion = r.explicacion;
    final dias = r.vuelveEnDias;
    return SuperficieIdentidad(
      elegible: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              r.acierto ? l.retoAcierto : l.retoFallo,
              style: texto.headlineSmall?.copyWith(
                color: r.acierto ? t.successText : t.text,
              ),
            ),
          ),
          if (explicacion != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(explicacion, style: texto.bodyLarge?.copyWith(color: t.text)),
          ],
          if (r.premio.topeAlcanzado) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l.retoTope,
              style: texto.bodySmall?.copyWith(color: t.textMuted),
            ),
          ],
          if (dias != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l.retoVuelve(dias),
              style: texto.bodySmall?.copyWith(color: t.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}
