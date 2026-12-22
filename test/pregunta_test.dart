import 'package:conocimiento_app_mobile/models/pregunta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('con autor, sin autor y con «| » vacío', () {
    final p = PreguntaPildora.de('¿Qué?\n- Uno | Ana\n- Dos\n- Tres | ')!;
    expect(p.enunciado, '¿Qué?');
    expect(p.opciones, [
      (texto: 'Uno', autor: 'Ana'),
      (texto: 'Dos', autor: null),
      (texto: 'Tres', autor: null),
    ]);
  });

  test('saltos \\r\\n, sangrías y pregunta en dos líneas', () {
    final p = PreguntaPildora.de('  ¿Qué\r\n  tal?\r\n\r\n  - a\r\n\t- b\r\n')!;
    expect(p.enunciado, '¿Qué tal?');
    expect(p.opciones.map((o) => o.texto), ['a', 'b']);
  });

  test('el último | separa al autor', () {
    final p = PreguntaPildora.de('¿?\n- a - b | c | Ada\n- e-f')!;
    expect(p.opciones[0], (texto: 'a - b | c', autor: 'Ada'));
    expect(p.opciones[1], (texto: 'e-f', autor: null));
  });

  test('lo de detrás de las opciones se ignora', () {
    final p = PreguntaPildora.de('¿?\n- a\n- b\nnota suelta')!;
    expect(p.enunciado, '¿?');
    expect(p.opciones, hasLength(2));
  });

  test('lo mal escrito da null', () {
    for (final t in [
      '',
      '¿Sola?',
      '¿?\n- una',
      '- a\n- b',
      '¿?\n- \n- una',
      '¿?\n-una\n-dos',
    ]) {
      expect(PreguntaPildora.de(t), isNull, reason: t);
    }
  });
}
