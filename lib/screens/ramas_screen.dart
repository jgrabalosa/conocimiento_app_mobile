import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/categoria_conocimiento.dart';
import '../models/preferencia_categoria.dart';
import '../services/analytics_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/error_carga.dart';
import '../widgets/fila_rama.dart';

/// «Tus ramas» (Perfil): encender y apagar de qué se proponen píldoras. Al
/// entrar están todas encendidas y no se pregunta (`PortalConocimiento`). Cada
/// toque se guarda al momento, y siempre queda una encendida.
class RamasScreen extends StatefulWidget {
  const RamasScreen({super.key});

  @override
  State<RamasScreen> createState() => _RamasScreenState();
}

class _RamasScreenState extends State<RamasScreen> {
  ServiciosConocimiento? _servicios;
  List<CategoriaConocimiento>? _ramas;
  Set<int> _activas = {};
  Object? _error;
  bool _guardando = false;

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
      final api = _servicios!.api;
      final (categorias, preferencias) = await (
        api.categorias(),
        api.preferencias(),
      ).wait;
      if (!mounted) return;
      setState(() {
        _ramas = [...categorias]..sort((a, b) => a.orden.compareTo(b.orden));
        _activas = {
          for (final p in preferencias)
            if (p.estado == estadoQuiere) p.categoriaId,
        };
      });
    } on ParallelWaitError catch (e) {
      if (!mounted) return;
      final (a, b) = e.errors as (AsyncError?, AsyncError?);
      setState(() => _error = (a ?? b)!.error);
    }
  }

  Future<void> _cambiar(CategoriaConocimiento rama, bool activa) async {
    if (_guardando) return;
    final l = AppLocalizations.of(context)!;
    final antes = _activas;
    final nuevas = {...antes};
    activa ? nuevas.add(rama.categoriaId) : nuevas.remove(rama.categoriaId);
    if (nuevas.isEmpty) {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.ramasFaltaUna)));
      return;
    }
    final s = _servicios!;
    setState(() {
      _activas = nuevas;
      _guardando = true;
    });
    try {
      await s.api.guardarPreferencias([
        for (final r in _ramas!)
          PreferenciaCategoria(
            categoriaId: r.categoriaId,
            nombre: r.nombre,
            icono: r.icono,
            color: r.color,
            estado: nuevas.contains(r.categoriaId)
                ? estadoQuiere
                : estadoNoQuiere,
          ),
      ]);
      s.avisarCambio();
      unawaited(AnalyticsConocimiento.ramasCambiadas(nuevas.length));
      if (mounted) setState(() => _guardando = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _activas = antes;
        _guardando = false;
      });
      MensajesError.enSnackBar(context, e, generico: l.ramasErrorGuardar);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.ramasEditarTitulo)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const FondoIdentidad(),
          SafeArea(child: _cuerpo(l)),
        ],
      ),
    );
  }

  Widget _cuerpo(AppLocalizations l) {
    final error = _error;
    if (error != null) {
      return ErrorCarga(error: error, onReintentar: () => unawaited(_cargar()));
    }
    final ramas = _ramas;
    if (ramas == null) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          l.ramasAyuda,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: tokens(context).textMuted),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final r in ramas)
          FilaRama(
            key: ValueKey('rama_${r.categoriaId}'),
            rama: r,
            activa: _activas.contains(r.categoriaId),
            alCambiar: (v) => unawaited(_cambiar(r, v)),
          ),
      ],
    );
  }
}
