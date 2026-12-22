import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../theme/papel.dart';

/// Una caja dentro del papel (el bocadillo de Nori, «¿Sigues ahí?»).
/// `SuperficieIdentidad` no conoce el papel: dentro de él va esta, con la forma
/// de la identidad. Fuera de un papel, la de siempre.
class CajaPapel extends StatelessWidget {
  const CajaPapel({
    super.key,
    required this.child,
    this.relleno = const EdgeInsets.all(AppSpacing.md),
    this.elegible = false,
  });

  final Widget child;
  final EdgeInsets relleno;

  /// Solo fuera del papel: lo pasa a `SuperficieIdentidad`.
  final bool elegible;

  @override
  Widget build(BuildContext context) {
    if (!hayPapel(context)) {
      return SuperficieIdentidad(
        elegible: elegible,
        relleno: relleno,
        child: child,
      );
    }
    final t = tintas(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: t.surface,
        shape: formaIdentidad(
          identidad(context),
          radio: identidad(context).radioSecundario,
          lado: BorderSide(color: t.aroVacio),
        ),
      ),
      child: Padding(padding: relleno, child: child),
    );
  }
}
