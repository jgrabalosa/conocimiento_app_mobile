import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/temas.dart';
import '../services/analytics_conocimiento.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/hoja_temas.dart';
import '../widgets/selector_temas.dart';

/// La primera vez: Nori se presenta y se eligen los temas, todos encendidos de
/// salida. Una sola pantalla; [alEmpezar] llega con ellos ya guardados.
class EntradaScreen extends StatefulWidget {
  const EntradaScreen({
    super.key,
    required this.temas,
    required this.alEmpezar,
  });

  final TemasUsuario temas;
  final VoidCallback alEmpezar;

  @override
  State<EntradaScreen> createState() => _EntradaScreenState();
}

class _EntradaScreenState extends State<EntradaScreen> {
  late Set<int> _apagados = widget.temas.apagados;
  bool _guardando = false;
  bool _fallo = false;

  Future<void> _empezar() async {
    final s = AmbitoConocimiento.de(context);
    setState(() {
      _guardando = true;
      _fallo = false;
    });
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
    unawaited(
      AnalyticsConocimiento.entradaTemas(
        widget.temas.subtemas.length - _apagados.length,
      ),
    );
    if (mounted) widget.alEmpezar();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final ninguno = _apagados.length >= widget.temas.subtemas.length;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: FondoIdentidad.conTexto()),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _nori(context, l),
                            const SizedBox(height: AppSpacing.md),
                            SelectorTemas(
                              temas: widget.temas.temas,
                              apagados: _apagados,
                              alCambiar: (v) {
                                if (!_guardando) setState(() => _apagados = v);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                PieTemas(
                  aviso: ninguno
                      ? l.temasFaltaUno
                      : _fallo
                      ? l.temasErrorGuardar
                      : null,
                  texto: l.entradaEmpezar,
                  alSeguir: ninguno || _guardando
                      ? null
                      : () => unawaited(_empezar()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _nori(BuildContext context, AppLocalizations l) {
    final t = tokens(context);
    final letra = Theme.of(context).textTheme;
    return ValueListenableBuilder<String?>(
      valueListenable: faseMascotaNotifier,
      builder: (context, fase, _) => Column(
        children: [
          ExcludeSemantics(
            child: MascotaAnimadaViva(
              fase: fase ?? 'HUEVO',
              estado: 'feliz',
              tamano: 128,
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
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.entradaTexto,
            textAlign: TextAlign.center,
            style: letra.bodyLarge?.copyWith(color: t.text),
          ),
        ],
      ),
    );
  }
}
