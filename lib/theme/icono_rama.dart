import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// El icono de una rama por su código, para la portada que no trae dibujo.
/// Sin distinguir mayúsculas; lo desconocido o `null`, un libro.
IconData iconoDeRama(String? codigo) => switch (codigo?.trim().toLowerCase()) {
  'mente' => LucideIcons.brain,
  'filosofia' => LucideIcons.landmark,
  'productividad' => LucideIcons.target,
  'finanzas' => LucideIcons.coins,
  _ => LucideIcons.bookOpen,
};
