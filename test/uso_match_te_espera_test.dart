// «Te espera en «Por leer»» se va cuando ya se ha leído o quitado.
import 'package:conocimiento_app_mobile/models/pestana.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_uso.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<Montaje> corazonYCerrar(WidgetTester t) async {
    pantalla(t, tamano: movil);
    final m = montaje();
    await t.pumpWidget(m.app(const HomeShell()));
    await asentar(t);
    await toca(t, k('match_si'));
    await toca(t, k('pildora_cerrar').first);
    expect(find.text((await textos()).matchGuardada), findsOneWidget);
    m.servicios.pedirPestana(PestanaConocimiento.biblioteca);
    await asentar(t);
    return m;
  }

  testWidgets('leída desde la Biblioteca, ya no espera ni se deshace', (
    t,
  ) async {
    final m = await corazonYCerrar(t);
    await toca(t, k('por_leer_1'));
    await hastaLaUltima(t);
    await toca(t, k('pildora_terminar'));
    expect(lecturas(m), 1);
    await toca(t, k('fin_otra'));
    await asentar(t);
    expect(find.text((await textos()).matchGuardada), findsNothing);
    expect(k('match_deshacer'), findsNothing);
  });

  testWidgets('quitada desde la Biblioteca, ya no espera', (t) async {
    final m = await corazonYCerrar(t);
    await toca(t, k('por_leer_quitar_1'));
    m.servicios.pedirPestana(PestanaConocimiento.match);
    await asentar(t);
    expect(find.text((await textos()).matchGuardada), findsNothing);
  });
}
