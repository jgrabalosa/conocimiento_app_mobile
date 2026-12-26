import 'dart:async';

import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/escribirnos.dart';

/// Los apartados de «Cómo funciona», en el orden en que se ven.
enum ApartadoComoFunciona {
  pildora,
  match,
  biblioteca,
  retos,
  freno,
  racha,
  monedas,
  escribenos;

  /// Los que tocan: los de los retos, solo si la app los enseña.
  static List<ApartadoComoFunciona> visibles({required bool conRetos}) => [
    for (final a in values)
      if (conRetos || (a != retos && a != freno)) a,
  ];

  String titulo(AppLocalizations t) => switch (this) {
    pildora => t.comoFuncionaPildoraTitulo,
    match => t.comoFuncionaMatchTitulo,
    biblioteca => t.comoFuncionaBibliotecaTitulo,
    retos => t.comoFuncionaRetosTitulo,
    freno => t.comoFuncionaFrenoTitulo,
    racha => t.comoFuncionaRachaTitulo,
    monedas => t.comoFuncionaMonedasTitulo,
    escribenos => t.comoFuncionaEscribenosTitulo,
  };

  String cuerpo(AppLocalizations t) => switch (this) {
    pildora => t.comoFuncionaPildoraCuerpo,
    match => t.comoFuncionaMatchCuerpo,
    biblioteca => t.comoFuncionaBibliotecaCuerpo,
    retos => t.comoFuncionaRetosCuerpo,
    freno => t.comoFuncionaFrenoCuerpo,
    racha => t.comoFuncionaRachaCuerpo,
    monedas => t.comoFuncionaMonedasCuerpo,
    escribenos => t.comoFuncionaEscribenosCuerpo,
  };
}

/// Cómo funciona la app, en apartados que se abren de uno en uno. Solo texto:
/// ninguna cifra de aquí la usa el código.
class ComoFuncionaScreen extends StatefulWidget {
  const ComoFuncionaScreen({super.key});

  @override
  State<ComoFuncionaScreen> createState() => _ComoFuncionaScreenState();
}

class _ComoFuncionaScreenState extends State<ComoFuncionaScreen> {
  ApartadoComoFunciona? _abierto;

  void _pulsar(ApartadoComoFunciona a) =>
      setState(() => _abierto = _abierto == a ? null : a);

  Widget _cuerpo(ApartadoComoFunciona a, AppLocalizations t) {
    final texto = Text(a.cuerpo(t));
    if (a != ApartadoComoFunciona.escribenos) return texto;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        texto,
        const SizedBox(height: AppSpacing.md),
        ElevatedButton(
          key: const ValueKey('como_funciona_escribir'),
          onPressed: () => unawaited(escribirnos(context)),
          child: Text(t.comoFuncionaEscribir),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(t.comoFuncionaTitulo)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: FondoIdentidad.conTexto()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                for (final a in ApartadoComoFunciona.visibles(
                  conRetos: AmbitoConocimiento.de(context).retosActivos,
                ))
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: ApartadoDesplegable(
                      key: ValueKey('apartado_${a.name}'),
                      titulo: a.titulo(t),
                      abierto: _abierto == a,
                      alPulsar: () => _pulsar(a),
                      cuerpo: _cuerpo(a, t),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
