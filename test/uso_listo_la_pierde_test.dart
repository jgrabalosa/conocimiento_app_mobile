// Si ni el servidor ni el teléfono la guardan, se avisa de que no contará.
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_uso.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('salir sin guardarla no se llama «Listo»', (t) async {
    pantalla(t, tamano: movil);
    final m = montaje();
    m.almacen.escrituraDevuelve = false;
    m.api.envios.addAll(const [LecturaFallida(sinRed), LecturaFallida(sinRed)]);
    await abre(t, m);
    await hastaLaUltima(t);
    await toca(t, k('pildora_terminar'));
    final rotulo = t
        .widget<Text>(
          find.descendant(of: k('pildora_listo'), matching: find.byType(Text)),
        )
        .data;
    await toca(t, k('pildora_listo'));
    expect(m.cola.pendientes.value, isEmpty, reason: 'se ha perdido');
    expect(rotulo, isNot('Listo'));
  });
}
