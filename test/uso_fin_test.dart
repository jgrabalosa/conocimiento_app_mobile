// El final dice por qué no hay monedas con el tope del día, y tiene su texto al
// releer.
import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/models/premio.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_uso.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('con el tope del día, lo dice', (t) async {
    pantalla(t, tamano: movil);
    final m = montaje();
    m.api.envios.add(
      const LecturaAceptada(
        ResultadoLectura(premio: Premio(topeAlcanzado: true)),
        nueva: true,
      ),
    );
    await abre(t, m);
    await hastaLaUltima(t);
    await toca(t, k('pildora_terminar'));
    expect(find.text((await textos()).retoTope), findsOneWidget);
  });

  testWidgets('releída, no es «Una idea más»', (t) async {
    pantalla(t, tamano: movil);
    final m = montaje();
    m.api.pildorasDadas = {3: pildoraPrueba(leida: true)};
    m.api.envios.add(const LecturaAceptada(ResultadoLectura(), nueva: true));
    await abre(t, m);
    await hastaLaUltima(t);
    await toca(t, k('pildora_terminar'));
    expect(find.text((await textos()).pildoraFin), findsNothing);
  });
}
