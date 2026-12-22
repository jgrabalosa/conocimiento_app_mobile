import 'package:conocimiento_app_mobile/widgets/vista_freno.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

void main() {
  for (final codigo in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('$codigo, letra ×$letra, a 320', (tester) async {
        pantalla(tester, identidad: codigo, letra: letra);
        final tocados = <String>[];
        for (final (n, texto) in [
          (0, 'Contesta unos cuantos y te abro'),
          (1, 'Contesta uno y te abro'),
          (4, 'Contesta 4 y te abro'),
        ]) {
          await tester.pumpWidget(
            Montaje().pestana(
              VistaFreno(
                faltan: n,
                alResponder: () => tocados.add('responder'),
                alVolver: () => tocados.add('volver'),
              ),
            ),
          );
          await asentar(tester);
          expect(find.textContaining(texto), findsOneWidget);
        }
        for (final k in ['freno_responder', 'freno_volver']) {
          await tester.ensureVisible(find.byKey(ValueKey(k)));
          await tester.tap(find.byKey(ValueKey(k)));
        }
        expect(tocados, ['responder', 'volver']);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
