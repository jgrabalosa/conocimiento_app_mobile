import 'package:conocimiento_app_mobile/theme/icono_rama.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  test('las tres ramas, su icono', () {
    expect(iconoDeRama('mente'), LucideIcons.brain);
    expect(iconoDeRama('filosofia'), LucideIcons.landmark);
    expect(iconoDeRama('productividad'), LucideIcons.target);
  });

  test('sin distinguir mayúsculas', () {
    expect(iconoDeRama('MENTE'), LucideIcons.brain);
    expect(iconoDeRama('Filosofia'), LucideIcons.landmark);
  });

  test('lo desconocido y null, un libro', () {
    expect(iconoDeRama('cocina'), LucideIcons.bookOpen);
    expect(iconoDeRama(''), LucideIcons.bookOpen);
    expect(iconoDeRama(null), LucideIcons.bookOpen);
  });
}
