// Mirando un solo tema: «Tus temas» manda, y «Buscarla» enseña lo que se busca.
import 'package:conocimiento_app_mobile/models/pestana.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/match_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_uso.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('al guardar «Tus temas», salen los elegidos', (t) async {
    pantalla(t, tamano: movil);
    final m = montaje();
    m.servicios.verSolo(subtemaPrueba);
    await t.pumpWidget(m.pestana(const MatchScreen()));
    await asentar(t);
    await toca(t, k('match_temas'));
    await toca(t, k('tema_1'));
    await toca(t, k('temas_seguir'));
    await asentar(t);
    expect(k('match_solo'), findsNothing);
  });

  testWidgets('«Buscarla» enseña lo que se busca', (t) async {
    pantalla(t, tamano: movil);
    final m = montaje();
    await m.servicios.copias.apuntarRecuerdo(
      pildoraPrueba(id: 2, leida: true),
      m.ahora.subtract(const Duration(days: 1)),
    );
    await t.pumpWidget(m.app(const HomeShell()));
    await asentar(t);
    m.servicios.pedirPestana(PestanaConocimiento.biblioteca);
    await asentar(t);
    m.servicios.verSolo(subtemaPrueba);
    m.servicios.pedirPestana(PestanaConocimiento.match);
    await asentar(t);
    expect(carta(1), findsOneWidget);
  });
}
