import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

/// Nori a 160 para un estado vacío, con su fase.
Widget noriDelVacio() => ValueListenableBuilder<String?>(
  valueListenable: faseMascotaNotifier,
  builder: (context, fase, _) => MascotaAnimadaViva(
    fase: fase ?? 'CRIA',
    estado: 'feliz',
    tamano: 160,
    vestida: true,
  ),
);

/// Varias filas de píldoras en una sola superficie, con una línea fina entre
/// ellas. Las filas van con `suelta: false`.
class ListaPildoras extends StatelessWidget {
  const ListaPildoras({super.key, required this.filas});

  final List<Widget> filas;

  @override
  Widget build(BuildContext context) {
    final t = tokens(context);
    final id = identidad(context);
    return SuperficieIdentidad(
      relleno: EdgeInsets.zero,
      child: ClipPath(
        clipper: ShapeBorderClipper(
          shape: formaIdentidad(id, radio: id.radioSecundario),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < filas.length; i++) ...[
              if (i > 0)
                Divider(
                  key: const ValueKey('lista_linea'),
                  height: 1,
                  thickness: 1,
                  color: t.inactivo,
                ),
              filas[i],
            ],
          ],
        ),
      ),
    );
  }
}
