import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../widgets/ajuste_aviso.dart';

/// El aviso diario, en su pantalla (se llega desde el Menú).
class AvisoScreen extends StatelessWidget {
  const AvisoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(t.menuAviso)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: FondoIdentidad()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: const [SuperficieIdentidad(child: AjusteAviso())],
            ),
          ),
        ],
      ),
    );
  }
}
