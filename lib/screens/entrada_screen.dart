import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/match.dart';
import '../models/temas.dart';
import '../services/analytics_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/letra_lectura.dart';
import '../widgets/error_carga.dart';
import '../widgets/gancho_entrada.dart';

/// Una píldora de la entrada, con su tema.
typedef Gancho = ({Tema tema, TarjetaMatch tarjeta});

/// Los que se enseñan: uno de cada tema y, si hay menos temas que sitios, más
/// de los que hay, por turnos.
List<Gancho> repartirGanchos(List<List<Gancho>> porTema) {
  final elegidos = <Gancho>[];
  for (var vuelta = 0; elegidos.length < EntradaScreen.sitios; vuelta++) {
    final antes = elegidos.length;
    for (final suyos in porTema) {
      if (vuelta < suyos.length && elegidos.length < EntradaScreen.sitios) {
        elegidos.add(suyos[vuelta]);
      }
    }
    if (elegidos.length == antes) break;
  }
  return elegidos;
}

/// La primera pantalla de quien llega nuevo: Nori pregunta «¿Cuál te cuento
/// primero?» y enseña el gancho de una píldora de cada tema, de las que da
/// Match. Se elige una, y nada más: los temas, todos encendidos, se cambian
/// después en «Tus temas».
///
/// Solo pregunta: abrir la píldora y dar la entrada por vista es de quien la
/// monta.
class EntradaScreen extends StatefulWidget {
  const EntradaScreen({
    super.key,
    required this.temas,
    required this.alElegir,
    required this.alNoHaber,
  });

  final TemasUsuario temas;

  /// La que ha elegido él, o Nori. Una sola vez.
  final ValueChanged<TarjetaMatch> alElegir;

  /// No hay ninguna que enseñar: aquí no se queda nadie.
  final VoidCallback alNoHaber;

  /// Cuántos ganchos se enseñan como mucho.
  static const int sitios = 4;

  /// Lo que se espera a los que faltan cuando ya ha llegado alguno.
  static const Duration paciencia = Duration(seconds: 4);

  @override
  State<EntradaScreen> createState() => _EntradaScreenState();
}

class _EntradaScreenState extends State<EntradaScreen> {
  /// `null` mientras se piden.
  List<Gancho>? _ganchos;
  Object? _error;
  bool _elegido = false;
  ServiciosConocimiento? _servicios;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    _servicios = AmbitoConocimiento.de(context);
    unawaited(_cargar());
  }

  Future<void> _cargar() async {
    if (_error != null) setState(() => _error = null);
    final temas = _temas();
    final porTema = List.filled(temas.length, const <Gancho>[]);
    Object? fallo;
    final todos = Future.wait([
      for (final (i, tema) in temas.indexed)
        () async {
          try {
            porTema[i] = await _deTema(tema);
          } catch (e) {
            fallo = e;
          }
        }(),
    ]);
    // Uno que tarda no deja esperando a los que ya están; sin ninguno, se sigue.
    await todos.timeout(
      EntradaScreen.paciencia,
      onTimeout: () => porTema.every((t) => t.isEmpty) ? todos : const [],
    );
    if (!mounted) return;
    final ganchos = repartirGanchos(porTema);
    if (ganchos.isEmpty && fallo == null) return widget.alNoHaber();
    setState(() {
      _ganchos = ganchos.isEmpty ? null : ganchos;
      _error = ganchos.isEmpty ? fallo : null;
    });
  }

  /// Los temas por los que se pregunta, en el orden del servidor. Si algún día
  /// son más que los sitios, al azar.
  List<Tema> _temas() {
    final temas = widget.temas.temas;
    if (temas.length <= EntradaScreen.sitios) return temas;
    final orden = List.generate(temas.length, (i) => i);
    _servicios!.barajar(orden);
    return [
      for (final i in orden.take(EntradaScreen.sitios).toList()..sort())
        temas[i],
    ];
  }

  /// Las de uno de sus subtemas, al azar; si de ese no hay, las de otro.
  Future<List<Gancho>> _deTema(Tema tema) async {
    final orden = List.generate(tema.subtemas.length, (i) => i);
    _servicios!.barajar(orden);
    for (final i in orden) {
      final lote = await _servicios!.api.match(subtemaId: tema.subtemas[i].id);
      final suyos = [
        for (final t in lote.tarjetas)
          if (t.pildora.gancho.isNotEmpty) (tema: tema, tarjeta: t),
      ];
      if (suyos.isNotEmpty) return suyos;
    }
    return const [];
  }

  void _elegir(TarjetaMatch t, {required bool nori}) {
    if (_elegido) return;
    _elegido = true;
    unawaited(HapticFeedback.lightImpact());
    unawaited(AnalyticsConocimiento.entradaPildora(t.id, nori: nori));
    widget.alElegir(t);
  }

  /// «Elige tú, Nori»: una de las que se ven.
  void _eligeNori() {
    final ganchos = _ganchos!;
    final orden = List.generate(ganchos.length, (i) => i);
    _servicios!.barajar(orden);
    _elegir(ganchos[orden.first].tarjeta, nori: true);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: FondoIdentidad.conTexto()),
          SafeArea(
            child: error == null
                // El nombre que le puso, si viene de otra app de Norday.
                ? ValueListenableBuilder<String?>(
                    valueListenable: nombreMascotaNotifier,
                    builder: (context, nombre, _) => _pregunta(
                      context,
                      nombre == null || nombre.trim().isEmpty
                          ? AppLocalizations.of(context)!.navNori
                          : nombre.trim(),
                    ),
                  )
                : ErrorCarga(
                    error: error,
                    onReintentar: () => unawaited(_cargar()),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _pregunta(BuildContext context, String nori) {
    final l = AppLocalizations.of(context)!;
    final letra = Theme.of(context).textTheme;
    // En un móvil estrecho, un paso menos: la pregunta cabe en una línea.
    final titular = MediaQuery.sizeOf(context).width < 380
        ? letra.headlineMedium
        : letra.headlineLarge;
    final ganchos = _ganchos;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _saludo(context, l.entradaSaludo(nori)),
                    const SizedBox(height: AppSpacing.md),
                    Semantics(
                      header: true,
                      child: Text(
                        ganchos?.length == 1
                            ? l.entradaPreguntaUna
                            : l.entradaPregunta,
                        textScaler: escalaTitular(context),
                        style: titular?.copyWith(
                          color: tokens(context).text,
                          height: 1.15,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AnimatedSwitcher(
                      duration:
                          MediaQuery.maybeDisableAnimationsOf(context) ?? false
                          ? Duration.zero
                          : AppMovimiento.medio,
                      child: ganchos == null
                          ? HuecosEntrada(
                              cuantos: math.min(
                                widget.temas.temas.length,
                                EntradaScreen.sitios,
                              ),
                            )
                          : _lista(ganchos),
                    ),
                  ],
                ),
              ),
            ),
            // Con una sola no hay nada que elegir.
            if (ganchos == null || ganchos.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: OutlinedButton(
                  key: const ValueKey('entrada_elige_nori'),
                  onPressed: ganchos == null ? null : _eligeNori,
                  child: Text(
                    l.entradaEligeTu(nori),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _lista(List<Gancho> ganchos) => Column(
    key: const ValueKey('entrada_ganchos'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final g in ganchos)
        GanchoEntrada(
          key: ValueKey('entrada_gancho_${g.tarjeta.id}'),
          tema: g.tema,
          tarjeta: g.tarjeta,
          alTocar: () => _elegir(g.tarjeta, nori: false),
        ),
    ],
  );

  /// Nori y lo que hace, en una fila.
  Widget _saludo(BuildContext context, String texto) {
    const alto = 88.0;
    return Row(
      children: [
        // Su imagen trae aire a los lados: el sitio es de lo que se ve.
        SizedBox(
          width: alto * 0.62,
          height: alto,
          child: OverflowBox(
            maxWidth: alto,
            child: ExcludeSemantics(
              child: ValueListenableBuilder<String?>(
                valueListenable: faseMascotaNotifier,
                builder: (context, fase, _) => MascotaAnimadaViva(
                  fase: fase ?? 'HUEVO',
                  estado: 'feliz',
                  tamano: alto,
                  permiteToque: false,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.ms),
        Expanded(
          child: Text(
            texto,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: tokens(context).text,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
