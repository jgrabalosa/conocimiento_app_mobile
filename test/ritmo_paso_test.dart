import 'package:conocimiento_app_mobile/models/ritmo_paso.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const frase = 'Un día cargó el barco. Allí iba **todo** lo que tenía.';

  test('acaba después de que dé tiempo a leer la frase', () {
    final r = RitmoPaso.de(frase);
    const dura = 1.6;
    expect(r.espera, inInclusiveRange(0.3, 1.3));
    expect(r.espera + dura / r.velocidad(dura), greaterThan(r.leer));
  });

  test('el primero casi no espera: aún no hay nada dibujado', () {
    expect(RitmoPaso.de(frase, primero: true).espera, 0.3);
  });

  test('un dibujo largo va a su velocidad, y uno corto no se atasca', () {
    final r = RitmoPaso.de(frase);
    expect(r.velocidad(7), 1);
    expect(r.velocidad(0.2), 0.5);
  });

  test('los signos y las negritas no son palabras', () {
    expect(RitmoPaso.de('**Lo siguió.**').leer, RitmoPaso.de('Lo siguió').leer);
    expect(RitmoPaso.de('').velocidad(1), 1);
  });
}
