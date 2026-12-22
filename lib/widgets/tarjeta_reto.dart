import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/reto.dart';
import '../services/api_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/color_rama.dart';
import '../theme/letra_lectura.dart';
import '../theme/papel.dart';
import 'brinco.dart';
import 'caja_papel.dart';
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

  /// Lo que hay que ver al contestar: la corrección (o el aviso) y el botón.
  final GlobalKey _claveAviso = GlobalKey();
  final GlobalKey _claveBoton = GlobalKey();

  ServiciosConocimiento get _servicios => AmbitoConocimiento.de(context);

  /// Tras pintar la respuesta (o el aviso), baja el scroll que la contiene:
  /// si caben la corrección y el botón, hasta verlos; si no, con el principio
  /// de la corrección arriba. Si ya se veía todo, no se mueve; sin scroll,
  /// nada.
  void _mostrarCorreccion() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scroll = Scrollable.maybeOf(context);
      final aviso = _claveAviso.currentContext?.findRenderObject();
      final boton = _claveBoton.currentContext?.findRenderObject();
      if (scroll == null || aviso == null || boton == null) return;
      final visor = RenderAbstractViewport.maybeOf(aviso);
      if (visor == null) return;
      final position = scroll.position;
      // El desplazamiento con el que el principio del aviso queda arriba, y el
      // que deja el final del botón abajo.
      final arriba = visor.getOffsetToReveal(aviso, 0).offset;
      final abajo = visor.getOffsetToReveal(boton, 1).offset;
      final destino =
          (abajo <= arriba ? position.pixels.clamp(abajo, arriba) : arriba)
              .clamp(position.minScrollExtent, position.maxScrollExtent)
              .toDouble();
      if ((destino - position.pixels).abs() < 0.5) return;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        position.jumpTo(destino);
      } else {
        unawaited(
          position.animateTo(
            destino,
            duration: AppMovimiento.medio,
            curve: AppMovimiento.curva,
          ),
        );
      }
    });
  }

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
      _mostrarCorreccion();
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
      _mostrarCorreccion();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tintas(context);
    final texto = Theme.of(context).textTheme;
    final lectura = LetraLectura.en(context, t.text);
    final r = _respuesta;
    final acabado = r != null || _yaContestado;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.reto.enunciado,
            style: lectura.titular(
              texto.headlineMedium?.copyWith(color: t.text),
            ),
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
          KeyedSubtree(key: _claveAviso, child: _correccion(l, t, r))
        else if (_yaContestado)
          KeyedSubtree(
            key: _claveAviso,
            child: Text(l.retoYaContestado, style: lectura.mediana),
          )
        else if (_error != null)
          KeyedSubtree(
            key: _claveAviso,
            child: Text(
              _sinRed(_error!)
                  ? l.retoSinRed
                  : MensajesError.de(
                      context,
                      _error!,
                      generico: l.retoErrorResponder,
                    ),
              style: lectura.mediana,
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        Column(
          key: _claveBoton,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
                // Apagado, el rótulo se lee: el de serie queda a 38 %.
                style: ElevatedButton.styleFrom(
                  disabledBackgroundColor: t.surface2,
                  disabledForegroundColor: ajustarContraste(t.textMuted, [
                    t.surface2,
                  ]),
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
        ),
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
    RespuestaReto r,
  ) {
    final texto = Theme.of(context).textTheme;
    final explicacion = r.explicacion;
    final dias = r.vuelveEnDias;
    return CajaPapel(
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
            Text(
              explicacion,
              style: LetraLectura.en(
                context,
                t.text,
              ).mediana.copyWith(height: 1.5),
            ),
          ],
          if (r.premio.topeAlcanzado) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(l.retoTope, style: LetraLectura.en(context, t.textMuted).nota),
          ],
          if (dias != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l.retoVuelve(dias),
              style: LetraLectura.en(context, t.textMuted).nota,
            ),
          ],
        ],
      ),
    );
  }
}
