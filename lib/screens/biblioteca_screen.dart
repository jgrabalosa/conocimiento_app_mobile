import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/categoria_conocimiento.dart';
import '../services/api_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/lista_coleccion.dart';
import '../widgets/lista_para_leer.dart';

/// Biblioteca: Para leer, Leídas y Guardadas, y en cada una, por rama. El
/// cuerpo de la pestaña (el shell pone el fondo y la barra).
class BibliotecaScreen extends StatefulWidget {
  const BibliotecaScreen({super.key, required this.activa});

  /// La fila de ramas solo sale con más píldoras que estas (sin filtrar).
  static const int minimoParaFiltrar = 12;

  /// Si es la pestaña que se ve.
  final bool activa;

  @override
  State<BibliotecaScreen> createState() => _BibliotecaScreenState();
}

class _BibliotecaScreenState extends State<BibliotecaScreen> {
  static const _paraLeer = 'para_leer';
  static const _leidas = 'leidas';
  static const _guardadas = 'guardadas';

  /// Cuántas tiene cada pestaña sin filtrar, cuando la lista lo ha dicho.
  final Map<String, int> _cuentas = {};

  ServiciosConocimiento? _servicios;

  /// `null` hasta que se decide con cuál abre (una sola vez, al montarse).
  String? _pestana;
  int? _ramaId;
  List<CategoriaConocimiento>? _ramas;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    _servicios = AmbitoConocimiento.de(context);
    unawaited(_decidirPestana());
    unawaited(_cargarRamas());
  }

  @override
  void didUpdateWidget(BibliotecaScreen anterior) {
    super.didUpdateWidget(anterior);
    // Si las ramas fallaron, se reintentan al volver a la pestaña.
    if (!anterior.activa && widget.activa && _ramas == null) {
      unawaited(_cargarRamas());
    }
  }

  void _contar(String pestana, int n) {
    if (!mounted || _cuentas[pestana] == n) return;
    setState(() => _cuentas[pestana] = n);
  }

  Future<void> _decidirPestana() async {
    String elegida;
    try {
      final cola = await _servicios!.api.cola();
      elegida = cola.isEmpty ? _leidas : _paraLeer;
    } catch (_) {
      // «Para leer» ya enseña su error y su «Reintentar».
      elegida = _paraLeer;
    }
    // Si la persona ya eligió, manda la persona.
    if (!mounted || _pestana != null) return;
    setState(() => _pestana = elegida);
  }

  Future<void> _cargarRamas() async {
    try {
      final ramas = await _servicios!.api.categorias();
      if (!mounted) return;
      setState(() => _ramas = [...ramas]..sort((a, b) => a.orden - b.orden));
    } catch (_) {
      // Sin ramas: solo «Todas».
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final pestana = _pestana;
    final cuenta = pestana == null ? null : _cuentas[pestana];
    final conFiltro =
        _ramaId != null ||
        (cuenta != null && cuenta > BibliotecaScreen.minimoParaFiltrar);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Semantics(
            header: true,
            child: Text(
              l.navBiblioteca,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
        ),
        PestanasBotones(
          prefijoClave: 'biblioteca_',
          elegida: pestana ?? '',
          alElegir: (id) => setState(() => _pestana = id),
          pestanas: [
            PestanaObjeto(
              id: _paraLeer,
              nombre: l.paraLeerTitulo,
              icono: LucideIcons.bookmarkPlus,
            ),
            PestanaObjeto(
              id: _leidas,
              nombre: l.bibliotecaLeidas,
              icono: LucideIcons.circleCheckBig,
            ),
            PestanaObjeto(
              id: _guardadas,
              nombre: l.bibliotecaGuardadas,
              icono: LucideIcons.bookmark,
            ),
          ],
        ),
        if (conFiltro) _filaRamas(l),
        Expanded(child: _cuerpo(pestana)),
      ],
    );
  }

  Widget _filaRamas(AppLocalizations l) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          ChoiceChip(
            key: const ValueKey('rama_todas'),
            label: Text(l.bibliotecaTodas),
            selected: _ramaId == null,
            onSelected: (_) => setState(() => _ramaId = null),
          ),
          for (final r in _ramas ?? const <CategoriaConocimiento>[]) ...[
            const SizedBox(width: AppSpacing.sm),
            ChoiceChip(
              key: ValueKey('rama_filtro_${r.categoriaId}'),
              label: Text(r.nombre),
              selected: _ramaId == r.categoriaId,
              onSelected: (_) => setState(() => _ramaId = r.categoriaId),
            ),
          ],
        ],
      ),
    );
  }

  Widget _cuerpo(String? pestana) {
    switch (pestana) {
      case null:
        return const Center(child: CircularProgressIndicator());
      case _paraLeer:
        return ListaParaLeer(
          ramaId: _ramaId,
          alContar: (n) => _contar(_paraLeer, n),
        );
      default:
        return ListaColeccion(
          key: ValueKey('$pestana-$_ramaId'),
          alContar: (n) => _contar(pestana, n),
          estado: pestana == _leidas
              ? EstadoColeccion.leida
              : EstadoColeccion.guardada,
          ramaId: _ramaId,
          activa: widget.activa,
        );
    }
  }
}
