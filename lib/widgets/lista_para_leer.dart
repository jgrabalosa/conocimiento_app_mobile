import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';
import '../screens/pildora_screen.dart';
import '../services/servicios_conocimiento.dart';
import 'error_carga.dart';
import 'fila_pildora.dart';

/// Lo que el usuario ha mandado a «Para leer», la más antigua primero. La usan
/// la pantalla de «Para leer» y la Biblioteca (con `ramaId`, solo una rama).
class ListaParaLeer extends StatefulWidget {
  const ListaParaLeer({super.key, this.ramaId});

  /// Si se da, solo las píldoras de esa rama. Se filtra aquí, sin pedir otra
  /// vez.
  final int? ramaId;

  @override
  State<ListaParaLeer> createState() => _ListaParaLeerState();
}

class _ListaParaLeerState extends State<ListaParaLeer> {
  ServiciosConocimiento? _servicios;
  List<PildoraResumen>? _cola;
  Object? _error;

  /// Cuenta las peticiones: solo la última pedida pinta lo que llega.
  int _vuelta = 0;

  /// Las que se están quitando (o ya quitadas, hasta que la lista recargue):
  /// un segundo toque no hace nada.
  final Set<int> _quitando = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    s.cambios.addListener(_alCambiar);
    unawaited(_pedir());
  }

  @override
  void dispose() {
    _servicios?.cambios.removeListener(_alCambiar);
    super.dispose();
  }

  void _alCambiar() => unawaited(_pedir());

  Future<void> _pedir() async {
    final vuelta = ++_vuelta;
    try {
      final nueva = await _servicios!.api.cola();
      if (!mounted || vuelta != _vuelta) return;
      setState(() {
        _cola = nueva;
        _error = null;
        _quitando.removeWhere((id) => !nueva.any((p) => p.id == id));
      });
    } catch (e) {
      if (!mounted || vuelta != _vuelta) return;
      if (_cola == null) setState(() => _error = e);
    }
  }

  void _reintentar() {
    setState(() => _error = null);
    unawaited(_pedir());
  }

  Future<void> _quitar(PildoraResumen p) async {
    if (!_quitando.add(p.id)) return;
    // Todo lo que hace falta después del `await` se coge antes: el «Deshacer»
    // vale aunque la lista ya no esté montada.
    final s = _servicios!;
    final l = AppLocalizations.of(context)!;
    final mensajes = ScaffoldMessenger.of(context);
    try {
      await s.api.quitarDeCola(p.id);
    } catch (e) {
      _quitando.remove(p.id);
      if (mounted) {
        MensajesError.enSnackBar(context, e, generico: l.paraLeerErrorQuitar);
      }
      return;
    }
    s.avisarCambio();
    mensajes
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l.paraLeerQuitada),
          action: SnackBarAction(
            label: l.paraLeerDeshacer,
            onPressed: () => unawaited(_deshacer(s, p.id)),
          ),
        ),
      );
  }

  /// Volver a ponerla: si ya estaba, el servidor no hace nada.
  static Future<void> _deshacer(ServiciosConocimiento s, int id) async {
    try {
      await s.api.ponerEnCola(id);
    } catch (_) {
      return;
    }
    s.avisarCambio();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final cola = _cola;
    if (cola == null) {
      final error = _error;
      if (error == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return ErrorCarga(error: error, onReintentar: _reintentar);
    }
    final ramaId = widget.ramaId;
    final ver = ramaId == null
        ? cola
        : [
            for (final p in cola)
              if (p.rama?.id == ramaId) p,
          ];
    if (ver.isEmpty) {
      return EstadoVacio(
        titulo: l.paraLeerVacioTitulo,
        texto: cola.isEmpty ? l.paraLeerVacioTexto : l.paraLeerVacioRama,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final p in ver)
                  FilaPildora(
                    key: ValueKey('para_leer_${p.id}'),
                    pildora: p,
                    conRama: true,
                    alTocar: () => unawaited(abrirPildora(context, p.id)),
                    accion: IconButton(
                      key: ValueKey('quitar_${p.id}'),
                      tooltip: l.paraLeerQuitar,
                      icon: const Icon(LucideIcons.x),
                      onPressed: () => unawaited(_quitar(p)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
