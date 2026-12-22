import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/screens/match_screen.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/analytics_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

Finder _clave(String k) => find.byKey(ValueKey(k));

void main() {
  late List<String> eventos;

  setUp(() {
    eventos = [];
    AnalyticsConocimiento.enviarEvento = (nombre, parametros) async {
      eventos.add('$nombre $parametros');
    };
  });
  tearDown(AnalyticsConocimiento.restaurar);

  Future<Montaje> abrir(
    WidgetTester tester, {
    PildoraCompleta? pildora,
    void Function(Montaje)? antes,
  }) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = Montaje();
    m.api.pildorasDadas = {3: pildora ?? pildoraPrueba()};
    antes?.call(m);
    await tester.pumpWidget(m.app(const PildoraScreen(pildoraId: 3)));
    await asentar(tester);
    return m;
  }

  Future<void> siguiente(WidgetTester tester) async {
    await tester.tap(_clave('pildora_siguiente'));
    await asentar(tester);
  }

  Future<void> cerrar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  test('sin Firebase no lanza', () async {
    AnalyticsConocimiento.restaurar();
    await AnalyticsConocimiento.frenoVisto(2);
  });

  testWidgets('cerrarla a medias dice en qué tarjeta', (tester) async {
    await abrir(tester);
    final total = pildoraPrueba().tarjetas.length;
    await siguiente(tester);
    await siguiente(tester);
    await cerrar(tester);
    expect(eventos, [
      'pildora_empezada {pildora: 3}',
      'pildora_abandonada {pildora: 3, pagina: 3, total: $total}',
    ]);
  });

  testWidgets('en la portada también cuenta; releer una ya leída, no', (
    tester,
  ) async {
    await abrir(tester);
    await cerrar(tester);
    expect(
      eventos.single,
      startsWith('pildora_abandonada {pildora: 3, pagina: 1'),
    );
    eventos.clear();
    await abrir(tester, pildora: pildoraPrueba(leida: true));
    await cerrar(tester);
    expect(eventos, isEmpty);
  });

  testWidgets('terminarla no es abandonarla, y la pregunta solo dice si se '
      'contestó', (tester) async {
    await abrir(
      tester,
      pildora: pildoraPrueba(pregunta: '¿Bostezan?\n\n- Sí | Ana Miga\n- No'),
    );
    await siguiente(tester);
    await tester.tap(_clave('pregunta_opcion_0'));
    await asentar(tester);
    while (_clave('pildora_siguiente').evaluate().isNotEmpty) {
      await siguiente(tester);
    }
    await tester.tap(_clave('pildora_terminar'));
    await asentar(tester);
    await cerrar(tester);
    expect(eventos, [
      'pildora_empezada {pildora: 3}',
      'pregunta_previa {pildora: 3, contestada: si}',
    ]);
  });

  testWidgets('el freno: que se vio y qué se hizo', (tester) async {
    await abrir(
      tester,
      antes: (m) => m.api.errores['pildora'] = errorApi(
        MotivoError.bandejaLlena,
        faltan: 2,
      ),
    );
    await tester.tap(_clave('freno_responder'));
    await asentar(tester);
    expect(eventos, [
      'freno_visto {faltan: 2}',
      'freno_decision {decision: responder}',
    ]);
  });

  testWidgets('Match: la decisión', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = Montaje();
    m.api.matchDados = [resumenPrueba(id: 1), resumenPrueba(id: 2)];
    await tester.pumpWidget(m.pestana(const MatchScreen(activa: true)));
    await asentar(tester);
    await tester.tap(find.text('No me interesa'));
    await asentar(tester);
    expect(eventos, ['match_decision {decision: no}']);
  });
}
