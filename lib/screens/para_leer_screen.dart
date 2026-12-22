import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../widgets/lista_para_leer.dart';

Future<void> abrirParaLeer(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const ParaLeerScreen()));

/// «Para leer»: lo que se mandó a la derecha en Match.
class ParaLeerScreen extends StatelessWidget {
  const ParaLeerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(l.paraLeerTitulo)),
      body: const Stack(
        children: [
          Positioned.fill(child: FondoIdentidad()),
          SafeArea(child: ListaParaLeer()),
        ],
      ),
    );
  }
}
