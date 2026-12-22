import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/lectura.dart';
import '../models/pildora.dart';
import '../models/premio.dart';
import '../services/api_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/color_rama.dart';
import '../widgets/barra_segmentos.dart';
import '../widgets/error_carga.dart';
import '../widgets/hoja_fuentes.dart';
import '../widgets/nori_dice.dart';
import '../widgets/paginas_pildora.dart';

/// Abre una píldora por encima de todo. Acaba al cerrarse.
Future<void> abrirPildora(BuildContext context, int pildoraId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PildoraScreen(pildoraId: pildoraId),
      ),
    );

enum _Fase { cargando, error, leyendo, enviando, falloEnvio, fin }

/// Una píldora: la portada, sus tarjetas de lado y, al terminar, lo ganado.
class PildoraScreen extends StatefulWidget {
  const PildoraScreen({super.key, required this.pildoraId});

  final int pildoraId;

  @override
  State<PildoraScreen> createState() => _PildoraScreenState();
}

class _PildoraScreenState extends State<PildoraScreen> {
  final PageController _paginas = PageController();
  ServiciosConocimiento? _servicios;
  _Fase _fase = _Fase.cargando;
  Object? _error;
  PildoraCompleta? _pildora;

  /// Las que se pasan después de la portada. Una de un tipo que esta versión
  /// no conoce se salta: el servidor puede ir por delante.
  List<Tarjeta> _tarjetas = const [];
  int _pagina = 0;
  bool _guardando = false;

  /// La lectura de esta vez: se crea una vez y los reintentos mandan la misma.
  PeticionLectura? _peticion;
  Premio _premio = const Premio();

  int get _total => _tarjetas.length + 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    _servicios = AmbitoConocimiento.de(context);
    unawaited(_cargar());
  }

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    if (_fase != _Fase.cargando) setState(() => _fase = _Fase.cargando);
    try {
      final p = await _servicios!.api.pildora(widget.pildoraId);
      if (!mounted) return;
      setState(() {
        _pildora = p;
        _tarjetas = [
          for (final t in p.tarjetas)
            if (t.tipo != TipoTarjeta.noriApertura &&
                t.tipo != TipoTarjeta.desconocida)
              t,
        ];
        _fase = _Fase.leyendo;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _fase = _Fase.error;
      });
    }
  }

  void _cerrar() => Navigator.of(context).pop();

  void _irA(int pagina) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _paginas.jumpToPage(pagina);
    } else {
      unawaited(
        _paginas.animateToPage(
          pagina,
          duration: AppMovimiento.medio,
          curve: AppMovimiento.curva,
        ),
      );
    }
  }

  Future<void> _terminar() async {
    // Ni a la vez ni dos veces: solo leyendo o tras un fallo.
    if (_fase != _Fase.leyendo && _fase != _Fase.falloEnvio) return;
    final s = _servicios!;
    final peticion = _peticion ??= PeticionLectura(
      clave: s.nuevaClave(),
      pildoraId: widget.pildoraId,
      leidaUtc: s.ahora().toUtc(),
    );
    setState(() => _fase = _Fase.enviando);
    final resultado = await s.api.enviarLectura(peticion);
    switch (resultado) {
      case LecturaAceptada(:final resultado):
        s.avisarCambio();
        solicitarRefrescoMascota();
        if (resultado.premio.logros.isNotEmpty) {
          unawaited(s.celebrar(resultado.premio.logros));
        }
        _pasarA(_Fase.fin, premio: resultado.premio);
      case LecturaRechazada():
        _pasarA(_Fase.fin);
      case LecturaFallida():
        _pasarA(_Fase.falloEnvio);
    }
  }

  void _pasarA(_Fase fase, {Premio premio = const Premio()}) {
    if (!mounted) return;
    setState(() {
      _fase = fase;
      _premio = premio;
    });
  }

  Future<void> _guardar() async {
    final p = _pildora;
    if (p == null || _guardando) return;
    final s = _servicios!;
    final aviso = ScaffoldMessenger.of(context);
    final fallo = AppLocalizations.of(context)!.guardadoError;
    final poner = !p.resumen.guardada;
    _guardando = true;
    try {
      await s.api.guardar(p.resumen.id, poner);
      s.avisarCambio();
      if (!mounted) return;
      setState(() => _pildora = p.conGuardada(poner));
    } catch (_) {
      if (mounted) aviso.showSnackBar(SnackBar(content: Text(fallo)));
    } finally {
      _guardando = false;
    }
  }

  void _verFuentes() => unawaited(
    HojaFuentes.mostrar(
      context,
      fuentes: _pildora!.fuentes,
      autores: _pildora!.autores,
    ),
  );

  void _compartir() {
    final r = _pildora!.resumen;
    final firma = AppLocalizations.of(context)!.compartirFirma;
    unawaited(_servicios!.compartir('${r.titulo}\n\n${r.gancho}\n\n$firma'));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        const FondoIdentidad(),
        switch (_fase) {
          _Fase.cargando => _marco(
            const Center(child: CircularProgressIndicator()),
          ),
          _Fase.error => _marco(_vistaError()),
          _Fase.leyendo || _Fase.enviando => _lectura(),
          _Fase.falloEnvio => _marco(_vistaFallo()),
          _Fase.fin => _marco(_vistaFin()),
        },
      ],
    ),
  );

  /// Lo que no es una tarjeta: cerrar arriba y [hijo] debajo.
  Widget _marco(Widget hijo) => SafeArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(alignment: Alignment.centerLeft, child: _botonCerrar()),
        Expanded(child: hijo),
      ],
    ),
  );

  Widget _botonCerrar([Color? color]) => IconButton(
    key: const ValueKey('pildora_cerrar'),
    onPressed: _cerrar,
    color: color ?? tokens(context).text,
    tooltip: AppLocalizations.of(context)!.pildoraCerrar,
    icon: const Icon(LucideIcons.x),
  );

  /// [hijo] con su scroll, a lo ancho de una columna de lectura. Si cabe, en
  /// medio (o arriba, con [arriba]).
  Widget _conScroll(Widget Function(double alto) hijo, {bool arriba = false}) =>
      LayoutBuilder(
        builder: (context, hueco) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: hueco.maxHeight - AppSpacing.sm * 2,
            ),
            child: Align(
              alignment: arriba ? Alignment.topCenter : Alignment.center,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: hijo(hueco.maxHeight),
              ),
            ),
          ),
        ),
      );

  // ── Leyendo ──────────────────────────────────────────────────────────────

  Widget _lectura() {
    if (_tarjetas.isEmpty) {
      final l = AppLocalizations.of(context)!;
      return _marco(
        EstadoVacio(
          titulo: l.pildoraErrorAbrir,
          texto: l.pildoraVacia,
          textoAccion: l.pildoraVolver,
          alAccion: _cerrar,
        ),
      );
    }
    final rama = colorDeRama(context, _pildora!.resumen.rama?.color);
    // Los iconos de la barra del sistema, legibles sobre lo que haya debajo.
    final fondo = _pagina == 0 ? rama : tokens(context).bg;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sobreRama(fondo).computeLuminance() > 0.5
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _paginas,
              itemCount: _total,
              onPageChanged: (i) => setState(() => _pagina = i),
              itemBuilder: (_, i) => i == 0 ? _portada(rama) : _hoja(i, rama),
            ),
          ),
          SafeArea(top: false, child: _botones()),
        ],
      ),
    );
  }

  Widget _portada(Color rama) {
    final encima = sobreRama(rama);
    return LayoutBuilder(
      builder: (context, hueco) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: hueco.maxHeight),
          child: PortadaPildora(
            pildora: _pildora!,
            rama: rama,
            alto: hueco.maxHeight,
            cabecera: Row(
              children: [
                _botonCerrar(encima),
                const Spacer(),
                ..._acciones(encima, portada: true),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hoja(int i, Color rama) {
    final tarjeta = _tarjetas[i - 1];
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Row(
            children: [
              _botonCerrar(),
              Expanded(
                child: BarraSegmentos(
                  key: const ValueKey('pildora_progreso'),
                  total: _total,
                  hechos: i + 1,
                  color: rama,
                  etiquetaSemantica: AppLocalizations.of(
                    context,
                  )!.pildoraProgreso(i + 1, _total),
                ),
              ),
              ..._acciones(tokens(context).text),
            ],
          ),
          Expanded(
            child: _conScroll(
              arriba: tarjeta.visualSvg != null,
              (alto) => switch (tarjeta.tipo) {
                TipoTarjeta.ultima => PaginaFinal(
                  tarjeta: tarjeta,
                  rama: rama,
                  acciones: [_botonFuentes(), _botonCompartir()],
                ),
                TipoTarjeta.noriCierre => NoriDice(
                  texto: tarjeta.texto,
                  tamano: 160,
                ),
                TipoTarjeta.contenido ||
                TipoTarjeta.noriApertura ||
                TipoTarjeta.desconocida => PaginaContenido(
                  tarjeta: tarjeta,
                  rama: rama,
                  // Que debajo del dibujo se vea que hay texto.
                  altoVisual: (alto * 0.55).clamp(120.0, 420.0),
                ),
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Los iconos de arriba a la derecha. Guardar, siempre; las fuentes y
  /// compartir, solo en la portada (en la tarjeta final van debajo, con su
  /// nombre).
  List<Widget> _acciones(Color color, {bool portada = false}) {
    final l = AppLocalizations.of(context)!;
    final guardada = _pildora!.resumen.guardada;
    return [
      if (portada) ...[
        IconButton(
          key: const ValueKey('pildora_fuentes'),
          onPressed: _verFuentes,
          color: color,
          tooltip: l.pildoraFuentes,
          icon: const Icon(LucideIcons.bookOpen),
        ),
        IconButton(
          key: const ValueKey('pildora_compartir'),
          onPressed: _compartir,
          color: color,
          tooltip: l.detalleCompartir,
          icon: const Icon(LucideIcons.share2),
        ),
      ],
      IconButton(
        key: const ValueKey('pildora_guardar'),
        onPressed: _guardar,
        color: color,
        tooltip: guardada ? l.guardadoQuitar : l.guardadoPoner,
        icon: Icon(guardada ? LucideIcons.bookmarkCheck : LucideIcons.bookmark),
      ),
    ];
  }

  Widget _botonFuentes() => TextButton.icon(
    key: const ValueKey('pildora_fuentes'),
    onPressed: _verFuentes,
    icon: const Icon(LucideIcons.bookOpen, size: 18),
    label: Text(AppLocalizations.of(context)!.pildoraFuentes),
  );

  Widget _botonCompartir() => TextButton.icon(
    key: const ValueKey('pildora_compartir'),
    onPressed: _compartir,
    icon: const Icon(LucideIcons.share2, size: 18),
    label: Text(AppLocalizations.of(context)!.detalleCompartir),
  );

  /// Los botones no son un extra del gesto: son la vía de quien no puede
  /// deslizar.
  Widget _botones() {
    final l = AppLocalizations.of(context)!;
    final enviando = _fase == _Fase.enviando;
    final ultima = _pagina == _total - 1;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          if (_pagina > 0) ...[
            IconButton.outlined(
              key: const ValueKey('pildora_anterior'),
              onPressed: enviando ? null : () => _irA(_pagina - 1),
              tooltip: l.pildoraAnterior,
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                shape: formaBotonIdentidad(identidad(context)),
                side: BorderSide(color: tokens(context).aroVacio),
              ),
              icon: const Icon(LucideIcons.chevronLeft),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: ElevatedButton(
              key: ValueKey(ultima ? 'pildora_terminar' : 'pildora_siguiente'),
              onPressed: enviando
                  ? null
                  : ultima
                  ? _terminar
                  : () => _irA(_pagina + 1),
              child: enviando
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      ultima
                          ? l.pildoraTerminar
                          : _pagina == 0
                          ? l.pildoraEmpezar
                          : l.pildoraSiguiente,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Lo que no es leer ────────────────────────────────────────────────────

  Widget _vistaError() {
    final l = AppLocalizations.of(context)!;
    final e = _error;
    final (String, String)? cerrada = switch (e) {
      ErrorConocimiento(motivo: MotivoError.nivelCerrado) => (
        l.nivelCerradoTitulo,
        l.nivelCerradoTexto,
      ),
      ErrorConocimiento(motivo: MotivoError.bandejaLlena) => (
        l.bandejaLlenaTitulo,
        l.bandejaLlenaTexto,
      ),
      _ => null,
    };
    if (cerrada == null) return ErrorCarga(error: e!, onReintentar: _cargar);
    return EstadoVacio(
      titulo: cerrada.$1,
      texto: cerrada.$2,
      textoAccion: l.pildoraVolver,
      alAccion: _cerrar,
    );
  }

  Widget _botonListo() => ElevatedButton(
    key: const ValueKey('pildora_listo'),
    onPressed: _cerrar,
    child: Text(AppLocalizations.of(context)!.pildoraListo),
  );

  Widget _vistaFallo() {
    final l = AppLocalizations.of(context)!;
    return _conScroll(
      (_) => NoriDice(
        texto: l.pildoraFalloEnvio,
        estado: 'dormida',
        debajo: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              key: const ValueKey('pildora_reintentar'),
              onPressed: _terminar,
              child: Text(l.pildoraProbarOtraVez),
            ),
            TextButton(
              key: const ValueKey('pildora_listo'),
              onPressed: _cerrar,
              child: Text(l.pildoraListo),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vistaFin() => _conScroll(
    (_) => NoriDice(
      texto: AppLocalizations.of(context)!.pildoraFin,
      estado: 'exultante',
      tamano: 160,
      debajo: Column(
        children: [
          LineaGanado(
            monedas: _premio.monedas,
            xp: _premio.xp,
            estilo: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: tokens(context).pointsText,
            ),
            ladoMoneda: 20,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(width: double.infinity, child: _botonListo()),
        ],
      ),
    ),
  );
}
