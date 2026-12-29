// Un toque de más no se salta una tarjeta, ni termina la píldora, ni se lleva
// el final.
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_uso.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final ms in [90, 150, 250]) {
    testWidgets('en la penúltima, no la termina ($ms ms)', (t) async {
      pantalla(t, tamano: movil);
      final m = montaje();
      await abre(t, m);
      for (var i = 0; i < 3; i++) {
        await toca(t, k('pildora_siguiente'));
      }
      await dosToques(t, k('pildora_siguiente'), ms);
      expect(lecturas(m), 0);
      expect(find.text('Y ahora, a dormir. Yo primero.'), findsOneWidget);
    });

    testWidgets('«Empezar» no se salta la primera ($ms ms)', (t) async {
      pantalla(t, tamano: movil);
      await abre(t, montaje());
      await dosToques(t, k('pildora_siguiente'), ms);
      expect(find.text('Una farola no hace verano'), findsOneWidget);
    });
  }

  testWidgets('«Saltar» no se lleva también la primera tarjeta', (t) async {
    pantalla(t, tamano: movil);
    final m = montaje();
    m.api.pildorasDadas = {
      3: pildoraPrueba(pregunta: '¿Tú qué crees?\n- Una\n- Otra'),
    };
    await abre(t, m);
    await toca(t, k('pildora_siguiente'));
    await dosToques(t, k('pildora_siguiente'), 150);
    expect(find.text('Una farola no hace verano'), findsOneWidget);
  });

  for (final ms in [150, 300, 450]) {
    testWidgets('«Terminar» no pulsa «Biblioteca», que sale debajo ($ms ms)', (
      t,
    ) async {
      pantalla(t, tamano: movil);
      final m = montaje();
      await abre(t, m);
      await hastaLaUltima(t);
      await dosToques(t, k('pildora_terminar'), ms);
      expect(find.byType(PildoraScreen), findsOneWidget);
      expect(m.servicios.pestanaPedida.value, isNull);
    });
  }
}
