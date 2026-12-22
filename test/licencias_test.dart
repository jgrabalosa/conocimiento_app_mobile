import 'dart:io';

import 'package:conocimiento_app_mobile/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cada fuente empaquetada lleva su licencia', (tester) async {
    final ficheros = ['google_fonts', 'assets/letras']
        .expand((d) => Directory(d).listSync())
        .where((f) => f.path.contains('OFL-'))
        .length;
    final licencias = await tester.runAsync(
      () => licenciasDeFuentes().toList(),
    );
    expect(licencias, hasLength(ficheros));
    for (final licencia in licencias!) {
      expect(
        licencia.paragraphs.map((p) => p.text).join(' '),
        contains('SIL OPEN FONT LICENSE'),
      );
    }
  });
}
