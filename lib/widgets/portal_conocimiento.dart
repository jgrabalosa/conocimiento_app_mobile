import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../models/preferencia_categoria.dart';
import '../screens/home_shell.dart';
import '../screens/ramas_screen.dart';
import '../services/servicios_conocimiento.dart';
import 'error_carga.dart';

/// Punto de entrada único tras login y tras restaurar sesión. Decide contra
/// el backend, no contra ningún flag local — "cuenta recién creada" y "ya
/// eligió ramas en esta app" son cosas distintas cuando la cuenta se
/// comparte entre apps del ecosistema: alguien puede abrir Conocimiento por
/// primera vez con una cuenta antigua de otra app de Norday.
///
/// La señal sale gratis del propio backend: en cuanto las ramas se guardan
/// una vez queda al menos una en QUIERE. Así que "cero en QUIERE" es
/// sinónimo exacto de "todavía no ha pasado por «Tus ramas»".
///
/// Es `StatefulWidget` y no `StatelessWidget` porque el `Future` tiene que
/// sobrevivir a los repintados: `MaterialApp` escucha `temaEquipadoNotifier`,
/// y crearlo dentro de `build()` dispararía una llamada nueva cada vez que
/// cambia el tema equipado.
class PortalConocimiento extends StatefulWidget {
  const PortalConocimiento({super.key});

  @override
  State<PortalConocimiento> createState() => _PortalConocimientoState();
}

class _PortalConocimientoState extends State<PortalConocimiento> {
  Future<List<PreferenciaCategoria>>? _futuro;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _futuro ??= AmbitoConocimiento.de(context).api.preferencias();
  }

  void _reintentar() {
    final futuro = AmbitoConocimiento.de(context).api.preferencias();
    setState(() {
      _futuro = futuro;
    });
  }

  Widget _sobreFondo(Widget hijo) => Scaffold(
    body: Stack(
      children: [
        const Positioned.fill(child: FondoIdentidad()),
        SafeArea(child: hijo),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PreferenciaCategoria>>(
      future: _futuro,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _sobreFondo(const Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          // Sin conexión al arrancar: no se puede decidir nada, pero tampoco
          // se debe dejar a alguien atascado en una rueda infinita.
          return _sobreFondo(
            ErrorCarga(error: snapshot.error!, onReintentar: _reintentar),
          );
        }
        final yaEligio = snapshot.data!.any((p) => p.estado == 'QUIERE');
        return yaEligio ? const HomeShell() : const RamasScreen();
      },
    );
  }
}
