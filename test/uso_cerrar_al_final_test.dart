// Con la última tarjeta contada, cerrar es haberla leído.
import 'package:conocimiento_app_mobile/screens/match_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_uso.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('leída entera y cerrada con la ✕, cuenta', (t) async {
    pantalla(t, tamano: movil);
    final m = montaje();
    await t.pumpWidget(m.pestana(const MatchScreen()));
    await asentar(t);
    await toca(t, k('match_si'));
    await hastaLaUltima(t);
    expect(find.text('Y ahora, a dormir. Yo primero.'), findsOneWidget);
    await toca(t, k('pildora_cerrar').first);
    if (k('fin_otra').evaluate().isNotEmpty) {
      await toca(t, k('pildora_cerrar').first);
    }
    expect(find.text((await textos()).matchGuardada), findsNothing);
    expect(lecturas(m), 1);
  });
}
