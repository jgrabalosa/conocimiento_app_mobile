import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../theme/papel.dart';

/// Cómo se ve una [OpcionRespuesta].
enum EstadoOpcion {
  normal,
  elegida,

  /// Ya corregida: la buena.
  correcta,

  /// Ya corregida: la que marcó, y no era.
  fallada,

  /// Ya corregida: ni la buena ni la suya.
  apagada,
}

/// Una respuesta que se toca, en grande y con el borde a la vista en las tres
/// identidades (la opción del core no lo lleva en Profundidad).
class OpcionRespuesta extends StatelessWidget {
  const OpcionRespuesta({
    super.key,
    required this.texto,
    this.nota,
    this.estado = EstadoOpcion.normal,
    this.acento,
    this.alPulsar,
  });

  final String texto;

  /// Una línea pequeña debajo («Tu respuesta»).
  final String? nota;
  final EstadoOpcion estado;

  /// El color de la elegida; por defecto, el de la identidad.
  final Color? acento;
  final VoidCallback? alPulsar;

  @override
  Widget build(BuildContext context) {
    final id = identidad(context);
    final t = tintas(context);
    final letra = Theme.of(context).textTheme;
    final marca = acento ?? t.primaryTrazo;
    final (Color borde, Color relleno, IconData? icono) = switch (estado) {
      EstadoOpcion.normal => (t.aroVacio, t.surface, null),
      EstadoOpcion.elegida => (
        marca,
        Color.alphaBlend(
          marca.withValues(alpha: AppOpacidad.seleccion),
          t.surface,
        ),
        null,
      ),
      EstadoOpcion.correcta => (
        t.success,
        Color.alphaBlend(
          t.success.withValues(alpha: AppOpacidad.seleccion),
          t.surface,
        ),
        LucideIcons.check,
      ),
      EstadoOpcion.fallada => (t.aroVacio, t.surface, LucideIcons.x),
      EstadoOpcion.apagada => (t.inactivo, Colors.transparent, null),
    };
    final forma = formaIdentidad(
      id,
      radio: id.radioSecundario,
      lado: BorderSide(color: borde, width: 2),
    );
    final apagada = estado == EstadoOpcion.apagada;
    return Semantics(
      container: true,
      button: true,
      enabled: alPulsar != null,
      selected:
          estado == EstadoOpcion.elegida || estado == EstadoOpcion.fallada,
      child: DecoratedBox(
        decoration: ShapeDecoration(shape: forma, color: relleno),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: alPulsar,
            customBorder: forma,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          texto,
                          style: letra.titleMedium?.copyWith(
                            color: apagada ? t.textMuted : t.text,
                          ),
                        ),
                        if (nota case final nota?)
                          Text(
                            nota,
                            style: letra.bodySmall?.copyWith(
                              color: t.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (icono != null) ...[
                    const SizedBox(width: AppSpacing.ms),
                    Icon(
                      icono,
                      size: 20,
                      color: estado == EstadoOpcion.correcta
                          ? t.success
                          : t.textMuted,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
