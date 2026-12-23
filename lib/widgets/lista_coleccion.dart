import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pestana.dart';
import '../models/pildora.dart';
import '../screens/pildora_screen.dart';
import '../services/api_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import 'error_carga.dart';
import 'fila_pildora.dart';
import 'lista_pildoras.dart';

/// Lo leído o lo guardado, en el orden en que lo manda el servidor (que es
/// quien filtra por rama). La Biblioteca la monta con una clave por pestaña y
/// rama: cambiar de una a otra es una lista nueva.
class ListaColeccion extends StatefulWidget {
  const ListaColeccion({
    super.key,
    required this.estado,
    required this.activa,
    this.ramaId,
    this.alContar,
  });

  /// Cuántas tiene, solo cuando no está filtrada por rama.
  final ValueChanged<int>? alContar;

  final EstadoColeccion estado;

  /// Si la pestaña está a la vista: con `false`, no pide nada.
  final bool activa;
  final int? ramaId;

  @override
  State<ListaColeccion> createState() => _ListaColeccionState();
}

class _ListaColeccionState extends State<ListaColeccion> {
  ServiciosConocimiento? _servicios;
  List<PildoraResumen>? _lista;
  Object? _error;

  /// Cuenta las peticiones: solo la última pedida pinta lo que llega.
  int _vuelta = 0;

  /// Lo último que se avisó con `alContar`.
  int? _contado;

  /// Las que se están marcando o desmarcando: ese botón no hace nada.
  final Set<int> _cambiando = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    s.cambios.addListener(_alCambiar);
    if (widget.activa) unawaited(_pedir());
  }

  @override
  void didUpdateWidget(ListaColeccion anterior) {
    super.didUpdateWidget(anterior);
    if (!anterior.activa && widget.activa) unawaited(_pedir());
  }

  @override
  void dispose() {
    _servicios?.cambios.removeListener(_alCambiar);
    super.dispose();
  }

  void _alCambiar() {
    if (widget.activa) unawaited(_pedir());
  }

  Future<void> _pedir() async {
    final vuelta = ++_vuelta;
    try {
      final nueva = await _servicios!.api.coleccion(
        categoriaId: widget.ramaId,
        estado: widget.estado,
      );
      if (!mounted || vuelta != _vuelta) return;
      setState(() {
        _lista = nueva;
        _error = null;
      });
    } catch (e) {
      if (!mounted || vuelta != _vuelta) return;
      // Si ya hay algo que enseñar, se queda lo de antes, sin aviso.
      if (_lista == null) setState(() => _error = e);
    }
  }

  void _reintentar() {
    setState(() => _error = null);
    unawaited(_pedir());
  }

  Future<void> _alternar(PildoraResumen p) async {
    if (!_cambiando.add(p.id)) return;
    final s = _servicios!;
    final l = AppLocalizations.of(context)!;
    try {
      await s.api.guardar(p.id, !p.guardada);
    } catch (e) {
      _cambiando.remove(p.id);
      if (mounted) {
        MensajesError.enSnackBar(context, e, generico: l.guardadoError);
      }
      return;
    }
    _cambiando.remove(p.id);
    s.avisarCambio();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final lista = _lista;
    if (lista == null) {
      final error = _error;
      if (error == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return ErrorCarga(error: error, onReintentar: _reintentar);
    }
    _contar(lista.length);
    final leidas = widget.estado == EstadoColeccion.leida;
    if (lista.isEmpty) {
      final conRama = widget.ramaId != null;
      return EstadoVacio(
        ilustracion: noriDelVacio(),
        titulo: leidas
            ? l.bibliotecaSinLeidasTitulo
            : l.bibliotecaSinGuardadasTitulo,
        texto: conRama
            ? l.bibliotecaVacioRama
            : leidas
            ? l.bibliotecaSinLeidasTexto
            : l.bibliotecaSinGuardadasTexto,
        textoAccion: leidas && !conRama ? l.bibliotecaLeerPrimera : null,
        alAccion: leidas && !conRama
            ? () => _servicios!.pedirPestana(PestanaConocimiento.match)
            : null,
      );
    }
    Widget fila(PildoraResumen p) => FilaPildora(
      key: ValueKey('coleccion_${p.id}'),
      pildora: p,
      conRama: true,
      suelta: false,
      alTocar: () => unawaited(abrirPildora(context, p.id)),
      accion: IconButton(
        key: ValueKey('guardar_${p.id}'),
        tooltip: p.guardada ? l.guardadoQuitar : l.guardadoPoner,
        icon: Icon(
          p.guardada ? LucideIcons.bookmarkCheck : LucideIcons.bookmark,
          color: p.guardada ? t.primaryTrazo : t.textMuted,
        ),
        onPressed: () => unawaited(_alternar(p)),
      ),
    );
    // En «Leídas», las que esperan su reto van primero; dentro de cada grupo,
    // el orden del servidor.
    final grupos = leidas
        ? [
            [
              for (final p in lista)
                if (p.estado == EstadoPildora.faltaReto) p,
            ],
            [
              for (final p in lista)
                if (p.estado != EstadoPildora.faltaReto) p,
            ],
          ]
        : [lista];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final g in grupos)
                  if (g.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: ListaPildoras(filas: [for (final p in g) fila(p)]),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Avisa de cuántas hay, sin filtrar y ya pintado (nunca dentro de `build`).
  void _contar(int n) {
    final aviso = widget.alContar;
    if (aviso == null || widget.ramaId != null || _contado == n) return;
    _contado = n;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) aviso(n);
    });
  }
}
