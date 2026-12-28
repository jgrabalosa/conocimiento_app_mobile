/// El hueco de los dibujos de las píldoras: este repositorio es público y ellos no.
/// Sin los de verdad, la app compila y se prueba igual, y esas píldoras salen con su
/// dibujo quieto. Cómo se ponen: `docs/procedimientos/los-dibujos-propios.md`.
library;

import 'src/dibujo_propio.dart';

export 'src/dibujo_propio.dart';

/// Cada píldora, por el nombre que lleva en su animación (`"dibujo": {"nombre": …}`).
const Map<String, DibujoPropio Function()> dibujosPropios = {};
