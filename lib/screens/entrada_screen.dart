import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pildora.dart';
import '../models/primera_pildora.dart';
import '../services/analytics_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/color_rama.dart';
import '../widgets/cartel_ruta.dart';
import '../widgets/dibujo_portada.dart';
import 'pildora_screen.dart';

/// La entrada de la primera vez: Nori se presenta y se elige entre tres
/// portadas. Acaba al cerrarse (o al ser sustituida por la píldora).
Future<void> abrirEntrada(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const EntradaScreen()));

enum _Fase { nori, portadas }

class EntradaScreen extends StatefulWidget {
  const EntradaScreen({super.key});

  /// Cuánto espera «Vamos» a las portadas antes de abrir la primera píldora.
  static const Duration espera = Duration(seconds: 3);

  /// Cuántas portadas se enseñan como mucho.
  static const int maximo = 3;

  /// Con la letra por encima de esto, las tarjetas pierden el dibujo.
  static const double letraGrande = 1.5;

  @override
  State<EntradaScreen> createState() => _EntradaScreenState();
}

class _EntradaScreenState extends State<EntradaScreen> {
  ServiciosConocimiento? _servicios;

  /// Las portadas; `null` si falló, o el servidor no las tiene.
  Future<List<PrimeraPildora>?>? _primeras;
  List<PrimeraPildora> _portadas = const [];
  _Fase _fase = _Fase.nori;

  /// «Vamos» pulsado y todavía sin resolver.
  bool _esperando = false;

  /// Ya se eligió (o se abrió la de Hoy): nada más se acepta.
  bool _cerrada = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    _primeras = _pedir(s);
  }

  Future<List<PrimeraPildora>?> _pedir(ServiciosConocimiento s) async {
    try {
      final lista = await s.api.primeras();
      return lista.length < 2
          ? null
          : lista.take(EntradaScreen.maximo).toList();
    } catch (_) {
      // 400 o 404 (servidor sin actualizar), sin red...: se sigue como antes.
      return null;
    }
  }

  Future<void> _vamos() async {
    if (_esperando || _cerrada) return;
    setState(() => _esperando = true);
    final lista = await _primeras!.timeout(
      EntradaScreen.espera,
      onTimeout: () => null,
    );
    if (!mounted || _cerrada) return;
    if (lista == null) {
      await _abrirLaDeHoy();
      return;
    }
    setState(() {
      _portadas = lista;
      _fase = _Fase.portadas;
      _esperando = false;
    });
  }

  /// Como antes de la entrada: la primera píldora de Hoy, o Hoy.
  Future<void> _abrirLaDeHoy() async {
    _cerrada = true;
    int? id;
    try {
      id = (await _servicios!.api.hoy()).siguiente?.id;
    } catch (_) {
      // Sin red se queda en Hoy, que ya enseña su error.
    }
    if (!mounted) return;
    final navegador = Navigator.of(context);
    if (id == null) {
      navegador.pop();
      return;
    }
    unawaited(navegador.pushReplacement(_rutaPildora(id)));
  }

  Route<void> _rutaPildora(int id) =>
      MaterialPageRoute<void>(builder: (_) => PildoraScreen(pildoraId: id));

  void _elegir(int indice) {
    if (_cerrada) return;
    _cerrada = true;
    final elegida = _portadas[indice].pildora.id;
    final s = _servicios!;
    unawaited(AnalyticsConocimiento.entradaElegida(elegida, indice + 1));
    unawaited(
      _guardarLasOtras([
        for (final (i, p) in _portadas.indexed)
          if (i != indice) p.pildora.id,
      ], s),
    );
    unawaited(Navigator.of(context).pushReplacement(_rutaPildora(elegida)));
  }

  /// Las otras, a «Para leer», en orden. Que una falle no se ve.
  Future<void> _guardarLasOtras(List<int> ids, ServiciosConocimiento s) async {
    for (final id in ids) {
      try {
        await s.api.ponerEnCola(id);
      } catch (_) {
        // Nadie ha pedido esto: no hay nada que decir.
      }
    }
    s.avisarCambio();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _fase == _Fase.nori,
      onPopInvokedWithResult: (hecho, _) {
        if (!hecho && _fase == _Fase.portadas && !_cerrada) {
          setState(() => _fase = _Fase.nori);
        }
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Positioned.fill(child: FondoIdentidad()),
            SafeArea(
              child: _fase == _Fase.nori ? _nori(context) : _eligir(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nori(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: ValueListenableBuilder<String?>(
                  valueListenable: faseMascotaNotifier,
                  builder: (context, fase, _) => Column(
                    children: [
                      ExcludeSemantics(
                        child: MascotaAnimadaViva(
                          fase: fase ?? 'HUEVO',
                          estado: 'feliz',
                          tamano: 220,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ValueListenableBuilder<String?>(
                        valueListenable: nombreMascotaNotifier,
                        builder: (context, nombre, _) {
                          final propio = nombre?.trim() ?? '';
                          return Semantics(
                            header: true,
                            child: Text(
                              propio.isEmpty
                                  ? l.entradaTitulo
                                  : l.entradaTituloNombre(propio),
                              textAlign: TextAlign.center,
                              style: letra.headlineLarge?.copyWith(
                                color: t.text,
                                height: 1.15,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.ms),
                      Text(
                        l.entradaTexto,
                        textAlign: TextAlign.center,
                        style: letra.bodyLarge?.copyWith(color: t.text),
                      ),
                      if ((fase ?? 'HUEVO') == 'HUEVO') ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l.entradaHuevo,
                          textAlign: TextAlign.center,
                          style: letra.bodyLarge?.copyWith(color: t.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ElevatedButton(
            key: const ValueKey('entrada_vamos'),
            onPressed: _esperando ? null : () => unawaited(_vamos()),
            child: Text(l.entradaVamos),
          ),
        ),
      ],
    );
  }

  Widget _eligir(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    final animar = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l.entradaElige,
                  textAlign: TextAlign.center,
                  style: letra.headlineLarge?.copyWith(
                    color: t.text,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _portadas.length == 2
                    ? l.entradaEligeTextoDos
                    : l.entradaEligeTexto,
                textAlign: TextAlign.center,
                style: letra.bodyLarge?.copyWith(color: t.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final (i, p) in _portadas.indexed) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                _conFundido(
                  animar: animar,
                  hijo: _Portada(primera: p, alTocar: () => _elegir(i)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _conFundido({required bool animar, required Widget hijo}) {
    if (!animar) return hijo;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMovimiento.corto,
      curve: AppMovimiento.curva,
      builder: (context, valor, hijo) => Opacity(opacity: valor, child: hijo),
      child: hijo,
    );
  }
}

/// Una portada a elegir: sobre el color de su rama, qué es y su dibujo.
class _Portada extends StatelessWidget {
  const _Portada({required this.primera, required this.alTocar});

  final PrimeraPildora primera;
  final VoidCallback alTocar;

  static const double _dibujo = 104;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final letra = Theme.of(context).textTheme;
    final id = identidad(context);
    final PildoraResumen p = primera.pildora;
    final rama = colorDeRama(context, p.rama?.color);
    final tinta = sobreRama(rama);
    final gancho = p.gancho.isEmpty ? p.titulo : p.gancho;
    final nombreRama = p.rama?.nombre ?? '';
    final grande =
        MediaQuery.textScalerOf(context).scale(1) > EntradaScreen.letraGrande;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: l.entradaPortadaEtiqueta(nombreRama, p.minutos, gancho),
      onTap: alTocar,
      child: Material(
        key: ValueKey('entrada_portada_${p.id}'),
        color: rama,
        shape: formaIdentidad(id, radio: id.radioHero),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: LayoutBuilder(
              builder: (context, caja) => Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          nombreRama.isEmpty
                              ? l.pildoraMinutos(p.minutos)
                              : l.entradaRamaMinutos(nombreRama, p.minutos),
                          style: letra.labelLarge?.copyWith(color: tinta),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          gancho,
                          style: letra.headlineSmall?.copyWith(color: tinta),
                        ),
                      ],
                    ),
                  ),
                  if (!grande &&
                      caja.maxWidth >= CartelRuta.anchoConDibujo) ...[
                    const SizedBox(width: AppSpacing.md),
                    SizedBox(
                      width: _dibujo,
                      child: ExcludeSemantics(
                        child: DibujoPortada(
                          svg: primera.portadaSvg,
                          rama: rama,
                          codigoRama: p.rama?.codigo,
                          alto: _dibujo,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
