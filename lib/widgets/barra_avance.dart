import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

/// La barra de avance en la tinta que le pasen, para ir encima de cualquier
/// color (la `BarraProgreso` del core es verde). La usan `CartelRuta` y
/// `CartelPildora`.
class BarraAvance extends StatelessWidget {
  const BarraAvance({
    super.key,
    required this.hechas,
    required this.total,
    required this.tinta,
  });

  final int hechas;
  final int total;
  final Color tinta;

  @override
  Widget build(BuildContext context) {
    final valor = total == 0 ? 0.0 : (hechas / total).clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.capsula),
        child: ColoredBox(
          color: tinta.withValues(alpha: 0.22),
          child: SizedBox(
            height: AppSpacing.sm,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: valor,
              child: ColoredBox(color: tinta),
            ),
          ),
        ),
      ),
    );
  }
}
