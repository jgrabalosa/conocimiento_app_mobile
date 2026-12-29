// La Biblioteca dice la verdad de una tapada de un tema apagado y de un filtro
// vacío.
import 'package:conocimiento_app_mobile/screens/biblioteca_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_uso.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('tapada de un tema apagado', (t) async {
    pantalla(t, tamano: const Size(393, 2400));
    await t.pumpWidget(montaje().pestana(const BibliotecaScreen(activa: true)));
    await asentar(t);
    await toca(t, k('biblioteca_apagados'));
    await toca(t, k('tapada_32'));
    expect(find.text((await textos()).tapadaAbierta('Bancos')), findsNothing);
  });

  testWidgets('un filtro sin nada, en un tema con dos leídas', (t) async {
    pantalla(t, tamano: const Size(393, 1200));
    await t.pumpWidget(montaje().pestana(const BibliotecaScreen(activa: true)));
    await asentar(t);
    await toca(t, k('biblioteca_tema'));
    await toca(t, k('tema_1'));
    await t.ensureVisible(k('filtro_guardadas'));
    await toca(t, k('filtro_guardadas'));
    expect(find.textContaining('nada todavía'), findsNothing);
  });
}
