import 'package:conocimiento_app_mobile/models/texto_tarjeta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TextoTarjeta.leer', () {
    test('antetítulo, titular y cuerpo', () {
      final t = TextoTarjeta.leer(
        '### Ana Miga\n## Pídele poco\n\nUno.\n\n**Dos.**',
      );
      expect(t.antetitulo, 'Ana Miga');
      expect(t.titular, 'Pídele poco');
      expect(t.cuerpo, 'Uno.\n\n**Dos.**');
    });

    test('cada uno es opcional', () {
      final solo = TextoTarjeta.leer('Hola.');
      expect(
        (solo.antetitulo, solo.titular, solo.cuerpo),
        (null, null, 'Hola.'),
      );
      final sinAnte = TextoTarjeta.leer('## Titular\nTexto');
      expect((sinAnte.antetitulo, sinAnte.titular), (null, 'Titular'));
      final sinTitular = TextoTarjeta.leer('### Ana\nTexto');
      expect((sinTitular.antetitulo, sinTitular.titular), ('Ana', null));
      expect(sinTitular.cuerpo, 'Texto');
    });

    test('saltos de Windows, líneas en blanco y texto vacío', () {
      final t = TextoTarjeta.leer('\r\n### Ana\r\n\r\n## Titular\r\n\r\nFin');
      expect((t.antetitulo, t.titular, t.cuerpo), ('Ana', 'Titular', 'Fin'));
      expect(TextoTarjeta.leer('').cuerpo, '');
    });

    test('una almohadilla a mitad del texto se queda en el cuerpo', () {
      final t = TextoTarjeta.leer('## Uno\nTexto\n## Dos');
      expect(t.titular, 'Uno');
      expect(t.cuerpo, 'Texto\n## Dos');
      expect(TextoTarjeta.leer('#pan duro').cuerpo, '#pan duro');
    });
  });

  group('TextoFinal.leer', () {
    test('la idea y, aparte, cómo aplicarlo, con mayúscula', () {
      final t = TextoFinal.leer(
        'La idea.\n\n**Cómo aplicarlo hoy:** corta el pan.',
      );
      expect(t.idea, 'La idea.');
      expect(t.aplicarlo, 'Corta el pan.');
    });

    test('sin ese párrafo, todo es la idea', () {
      final t = TextoFinal.leer('Una.\n\n**Dos** negritas.');
      expect(t.idea, 'Una.\n\n**Dos** negritas.');
      expect(t.aplicarlo, isNull);
    });

    test('con los dos puntos fuera de la negrita, o vacío', () {
      expect(
        TextoFinal.leer('A.\r\n\r\n**Cómo aplicarlo hoy**: prueba.').aplicarlo,
        'Prueba.',
      );
      expect(TextoFinal.leer('A.\n\n**Cómo aplicarlo hoy:**').aplicarlo, null);
    });

    test('de dónde sale: todo lo que va detrás, aparte', () {
      final t = TextoFinal.leer(
        'La idea.\n\n**Cómo aplicarlo hoy:** corta el pan.\n\n'
        '**De dónde sale:** *El pan*, de Ana Miga.\n\nOjo: es solo un libro.',
      );
      expect(t.idea, 'La idea.');
      expect(t.aplicarlo, 'Corta el pan.');
      expect(t.deDonde, '*El pan*, de Ana Miga.\n\nOjo: es solo un libro.');
      expect(TextoFinal.leer('A.').deDonde, isNull);
      expect(TextoFinal.leer('A.\n\n**De dónde sale:**').deDonde, isNull);
    });
  });
}
