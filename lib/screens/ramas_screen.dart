import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/categoria_conocimiento.dart';
import '../models/preferencia_categoria.dart';
import '../services/analytics_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/error_carga.dart';
import '../widgets/tarjeta_categoria.dart';
import 'home_shell.dart';

/// «Tus ramas»: de qué quiere el usuario recibir píldoras (Sí / Neutral / No),
/// con al menos una en Sí. La misma pantalla sirve en la entrada y, con
/// [editar], para cambiarlas desde el Perfil. No pregunta nada más.
class RamasScreen extends StatefulWidget {
  const RamasScreen({super.key, this.editar = false});

  /// Desde el Perfil: con barra, y al guardar se cierra con `true`.
  final bool editar;

  @override
  State<RamasScreen> createState() => _RamasScreenState();
}

class _RamasScreenState extends State<RamasScreen> {
  Future<List<({CategoriaConocimiento rama, String estado})>>? _futuro;
  final Map<int, String> _estados = {};
  bool _guardando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _futuro ??= _cargar();
  }

  Future<List<({CategoriaConocimiento rama, String estado})>> _cargar() async {
    final api = AmbitoConocimiento.de(context).api;
    final resultados = await Future.wait<Object>([
      api.categorias(),
      api.preferencias(),
    ]);
    final categorias = [...resultados[0] as List<CategoriaConocimiento>]
      ..sort((a, b) => a.orden.compareTo(b.orden));
    final elegidas = {
      for (final p in resultados[1] as List<PreferenciaCategoria>)
        p.categoriaId: p.estado,
    };
    return [
      for (final c in categorias)
        (rama: c, estado: elegidas[c.categoriaId] ?? estadoNeutral),
    ];
  }

  void _reintentar() {
    final futuro = _cargar();
    setState(() {
      _futuro = futuro;
      _estados.clear();
    });
  }

  Future<void> _guardar(
    List<({CategoriaConocimiento rama, String estado})> ramas,
  ) async {
    if (_guardando) return;
    final servicios = AmbitoConocimiento.de(context);
    setState(() => _guardando = true);
    try {
      await servicios.api.guardarPreferencias([
        for (final r in ramas)
          PreferenciaCategoria(
            categoriaId: r.rama.categoriaId,
            nombre: r.rama.nombre,
            icono: r.rama.icono,
            color: r.rama.color,
            estado: _estados[r.rama.categoriaId] ?? r.estado,
          ),
      ]);
      servicios.avisarCambio();
      if (!mounted) return;
      if (widget.editar) {
        Navigator.pop(context, true);
      } else {
        unawaited(
          AnalyticsConocimiento.ramasElegidas(
            ramas
                .where(
                  (r) =>
                      (_estados[r.rama.categoriaId] ?? r.estado) ==
                      estadoQuiere,
                )
                .length,
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(
            builder: (_) => const HomeShell(abrirPrimera: true),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            MensajesError.de(
              context,
              e,
              generico: AppLocalizations.of(context)!.ramasErrorGuardar,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: widget.editar ? AppBar(title: Text(l.ramasEditarTitulo)) : null,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: FondoIdentidad()),
          SafeArea(
            child:
                FutureBuilder<
                  List<({CategoriaConocimiento rama, String estado})>
                >(
                  future: _futuro,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return ErrorCarga(
                        error: snapshot.error!,
                        onReintentar: _reintentar,
                      );
                    }
                    return _contenido(snapshot.data!);
                  },
                ),
          ),
        ],
      ),
    );
  }

  Widget _contenido(List<({CategoriaConocimiento rama, String estado})> ramas) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final textos = Theme.of(context).textTheme;
    String estadoDe(({CategoriaConocimiento rama, String estado}) r) =>
        _estados[r.rama.categoriaId] ?? r.estado;
    final hayQuiere = ramas.any((r) => estadoDe(r) == estadoQuiere);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              if (!widget.editar)
                Semantics(
                  header: true,
                  child: Text(
                    l.ramasTitulo,
                    style: textos.headlineMedium?.copyWith(color: t.text),
                  ),
                ),
              if (!widget.editar) const SizedBox(height: AppSpacing.sm),
              Text(
                l.ramasAyuda,
                style: textos.bodyMedium?.copyWith(color: t.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final r in ramas)
                TarjetaCategoria(
                  key: ValueKey('rama_${r.rama.categoriaId}'),
                  nombre: r.rama.nombre,
                  descripcion: r.rama.descripcion,
                  icono: r.rama.icono,
                  color: r.rama.color,
                  estado: estadoDe(r),
                  onCambio: (nuevo) =>
                      setState(() => _estados[r.rama.categoriaId] = nuevo),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!hayQuiere)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    l.ramasFaltaUna,
                    textAlign: TextAlign.center,
                    style: textos.bodySmall?.copyWith(color: t.textMuted),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const ValueKey('ramas_guardar'),
                  onPressed: hayQuiere && !_guardando
                      ? () => _guardar(ramas)
                      : null,
                  child: _guardando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(widget.editar ? l.ramasGuardar : l.ramasEmpezar),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
