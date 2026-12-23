import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/temas.dart';
import '../services/analytics_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import 'error_carga.dart';
import 'selector_temas.dart';

/// «Tus temas»: la abren Match y la Biblioteca. `true` si se guardó un cambio.
/// Cerrarla sin «Listo» no guarda nada.
Future<bool> mostrarHojaTemas(BuildContext context) async {
  final id = identidad(context);
  final cambio = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: tokens(context).surface,
    shape: formaIdentidad(id, radio: id.radioHero),
    builder: (_) => const HojaTemas(),
  );
  return cambio ?? false;
}

class HojaTemas extends StatefulWidget {
  const HojaTemas({super.key});

  @override
  State<HojaTemas> createState() => _HojaTemasState();
}

class _HojaTemasState extends State<HojaTemas> {
  ServiciosConocimiento? _servicios;
  TemasUsuario? _temas;
  Set<int> _apagados = {};
  Object? _error;
  bool _guardando = false;

  /// El último «Listo» no se pudo guardar. Se dice aquí dentro: un aviso de
  /// abajo quedaría tapado por la hoja.
  bool _fallo = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    _servicios = AmbitoConocimiento.de(context);
    unawaited(_cargar());
  }

  Future<void> _cargar() async {
    if (_error != null) setState(() => _error = null);
    try {
      final temas = await _servicios!.api.temas();
      if (!mounted) return;
      setState(() {
        _temas = temas;
        _apagados = temas.apagados;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _guardar() async {
    final temas = _temas!;
    final navegador = Navigator.of(context);
    final antes = temas.apagados;
    if (antes.length == _apagados.length && antes.containsAll(_apagados)) {
      navegador.pop(false);
      return;
    }
    setState(() {
      _guardando = true;
      _fallo = false;
    });
    final s = _servicios!;
    try {
      await s.api.guardarTemas(_apagados);
    } catch (_) {
      if (mounted) {
        setState(() {
          _guardando = false;
          _fallo = true;
        });
      }
      return;
    }
    s.avisarCambio();
    unawaited(
      AnalyticsConocimiento.temasCambiados(
        temas.subtemas.length - _apagados.length,
      ),
    );
    if (navegador.mounted && mounted) navegador.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    final temas = _temas;
    final error = _error;
    if (temas == null) {
      return SizedBox(
        height: 320,
        child: error == null
            ? const Center(child: CircularProgressIndicator())
            : ErrorCarga(
                error: error,
                onReintentar: () => unawaited(_cargar()),
              ),
      );
    }
    final ninguno = _apagados.length >= temas.subtemas.length;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l.temasTitulo,
                      style: letra.headlineMedium?.copyWith(color: t.text),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l.temasAyuda,
                    style: letra.bodyMedium?.copyWith(color: t.textMuted),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SelectorTemas(
                    temas: temas.temas,
                    apagados: _apagados,
                    alCambiar: (v) {
                      if (!_guardando) setState(() => _apagados = v);
                    },
                  ),
                ],
              ),
            ),
          ),
          PieTemas(
            aviso: ninguno
                ? l.temasFaltaUno
                : _fallo
                ? l.temasErrorGuardar
                : null,
            texto: l.temasListo,
            alSeguir: ninguno || _guardando
                ? null
                : () => unawaited(_guardar()),
          ),
        ],
      ),
    );
  }
}

/// El botón de abajo de la elección de temas, con su aviso encima si lo hay.
class PieTemas extends StatelessWidget {
  const PieTemas({
    super.key,
    this.aviso,
    required this.texto,
    required this.alSeguir,
  });

  final String? aviso;
  final String texto;
  final VoidCallback? alSeguir;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (aviso case final aviso?)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Semantics(
              liveRegion: true,
              child: Text(
                aviso,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: tokens(context).text),
              ),
            ),
          ),
        ElevatedButton(
          key: const ValueKey('temas_seguir'),
          onPressed: alSeguir,
          child: Text(texto),
        ),
      ],
    ),
  );
}
