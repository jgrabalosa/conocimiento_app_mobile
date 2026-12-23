import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/aviso.dart';
import '../services/servicios_conocimiento.dart';

/// El aviso diario: se enciende o apaga y se elige la hora. Aquí solo se
/// guarda la preferencia; el aviso lo manda el servidor. Si el móvil no deja
/// pasar avisos, lo dice y ofrece arreglarlo.
class AjusteAviso extends StatefulWidget {
  const AjusteAviso({super.key});

  @override
  State<AjusteAviso> createState() => _AjusteAvisoState();
}

class _AjusteAvisoState extends State<AjusteAviso> {
  ServiciosConocimiento? _servicios;
  AvisoDiario? _aviso;
  bool _cargando = true;
  bool _fallo = false;
  bool _guardando = false;

  /// Android no deja pasar los avisos: encendido, no llegaría nada.
  bool _sinPermiso = false;
  bool _pidiendo = false;
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    // Puede volver de los ajustes del móvil con el permiso ya dado.
    _ciclo = AppLifecycleListener(onResume: () => unawaited(_mirarPermiso()));
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  static final RegExp _formatoHora = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    _servicios = AmbitoConocimiento.de(context);
    unawaited(_cargar());
    unawaited(_mirarPermiso());
  }

  Future<void> _mirarPermiso() async {
    try {
      final dado = await _servicios!.permisoAvisos();
      if (mounted) setState(() => _sinPermiso = !dado);
    } catch (e) {
      debugPrint('Aviso: no se pudo mirar el permiso: $e');
    }
  }

  /// Pide el permiso. Si Android ya no pregunta, abre sus ajustes, salvo con
  /// [soloPreguntar].
  Future<void> _pedirPermiso({bool soloPreguntar = false}) async {
    if (_pidiendo) return;
    setState(() => _pidiendo = true);
    final s = _servicios!;
    try {
      if (await s.bloqueadoEnAjustes()) {
        if (!soloPreguntar) await s.abrirAjustes();
      } else {
        final usuarioId = await s.usuarioActual();
        if (usuarioId != null) await s.pedirAvisos(usuarioId);
      }
    } catch (e) {
      debugPrint('Aviso: no se pudo pedir el permiso: $e');
    }
    await _mirarPermiso();
    if (mounted) setState(() => _pidiendo = false);
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _fallo = false;
    });
    try {
      final a = await _servicios!.api.aviso();
      if (!mounted) return;
      setState(() {
        _aviso = a;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fallo = true;
        _cargando = false;
      });
    }
  }

  /// `HH:mm` a hora; si no se entiende, las 20:00.
  TimeOfDay _horaDe(String texto) {
    final m = _formatoHora.firstMatch(texto);
    if (m == null) return const TimeOfDay(hour: 20, minute: 0);
    return TimeOfDay(
      hour: int.parse(m.group(1)!),
      minute: int.parse(m.group(2)!),
    );
  }

  String _textoDe(TimeOfDay h) =>
      '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}';

  Future<void> _guardar(AvisoDiario nuevo) async {
    if (_guardando) return;
    final api = _servicios!.api;
    final anterior = _aviso;
    setState(() {
      _aviso = nuevo;
      _guardando = true;
    });
    try {
      final guardado = await api.guardarAviso(nuevo);
      if (!mounted) return;
      setState(() {
        _aviso = guardado;
        _guardando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _aviso = anterior;
        _guardando = false;
      });
      MensajesError.enSnackBar(
        context,
        e,
        generico: AppLocalizations.of(context)!.avisoErrorGuardar,
      );
    }
  }

  Future<void> _elegirHora() async {
    final actual = _aviso;
    if (actual == null || _guardando) return;
    final inicial = _horaDe(actual.hora);
    final elegida = await showTimePicker(
      context: context,
      initialTime: inicial,
    );
    if (elegida == null || !mounted) return;
    final texto = _textoDe(elegida);
    if (texto == actual.hora) return;
    await _guardar(actual.copia(hora: texto));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final aviso = _aviso;

    if (_fallo) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilaCuenta(icono: LucideIcons.bellRing, etiqueta: t.avisoTitulo),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.xs),
              child: Text(
                t.avisoNoCarga,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: tokens(context).textMuted,
                ),
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('aviso_reintentar'),
            onPressed: () => unawaited(_cargar()),
            child: Text(t.errorReintentar),
          ),
        ],
      );
    }

    if (_cargando || aviso == null) {
      return FilaCuenta(
        key: const ValueKey('aviso_activo'),
        icono: LucideIcons.bellRing,
        etiqueta: t.avisoTitulo,
        ayuda: t.avisoAyuda,
        control: const Switch.adaptive(value: false, onChanged: null),
      );
    }

    final formato24 = MediaQuery.alwaysUse24HourFormatOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilaCuenta(
          key: const ValueKey('aviso_activo'),
          icono: LucideIcons.bellRing,
          etiqueta: t.avisoTitulo,
          ayuda: t.avisoAyuda,
          control: Switch.adaptive(
            value: aviso.activo,
            onChanged: _guardando
                ? null
                : (v) {
                    unawaited(_guardar(aviso.copia(activo: v)));
                    if (v && _sinPermiso) {
                      unawaited(_pedirPermiso(soloPreguntar: true));
                    }
                  },
          ),
        ),
        if (aviso.activo && _sinPermiso)
          FilaCuenta(
            key: const ValueKey('aviso_permiso'),
            icono: LucideIcons.bellOff,
            etiqueta: t.avisoDarPermiso,
            ayuda: t.avisoSinPermiso,
            alTocar: _pidiendo ? null : () => unawaited(_pedirPermiso()),
          ),
        if (aviso.activo)
          FilaCuenta(
            key: const ValueKey('aviso_hora'),
            icono: LucideIcons.clock,
            etiqueta: t.avisoHora,
            valor: MaterialLocalizations.of(context).formatTimeOfDay(
              _horaDe(aviso.hora),
              alwaysUse24HourFormat: formato24,
            ),
            alTocar: _guardando ? null : () => unawaited(_elegirHora()),
          ),
      ],
    );
  }
}
