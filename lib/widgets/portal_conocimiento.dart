import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../screens/home_shell.dart';
import '../services/servicios_conocimiento.dart';
import 'error_carga.dart';
import 'fila_rama.dart';

/// Punto de entrada único tras login y tras restaurar sesión. Decide contra
/// el backend, no contra ningún flag local — "cuenta recién creada" y "ya
/// eligió ramas en esta app" son cosas distintas cuando la cuenta se
/// comparte entre apps del ecosistema: alguien puede abrir Conocimiento por
/// primera vez con una cuenta antigua de otra app de Norday.
///
/// La señal sale gratis del propio backend: en cuanto las ramas se guardan
/// una vez queda al menos una en QUIERE. Así que "cero en QUIERE" es
/// sinónimo exacto de "primera vez en esta app". A esa persona no se le
/// pregunta nada: se le activan todas y se abre su primera píldora. Las quita
/// o las pone cuando quiera en «Tus ramas» (Perfil).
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
  /// Si es la primera vez de esta cuenta en la app.
  Future<bool>? _futuro;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _futuro ??= _entrar();
  }

  Future<bool> _entrar() async {
    final api = AmbitoConocimiento.de(context).api;
    final ramas = await api.preferencias();
    if (ramas.any((p) => p.estado == estadoQuiere)) return false;
    // Sin ramas en el servidor no hay nada que activar (ni nada que leer).
    if (ramas.isNotEmpty) {
      await api.guardarPreferencias([
        for (final r in ramas) r.conEstado(estadoQuiere),
      ]);
    }
    return true;
  }

  void _reintentar() {
    final futuro = _entrar();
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
    return FutureBuilder<bool>(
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
        return HomeShell(abrirPrimera: snapshot.data!);
      },
    );
  }
}
