// Con TalkBack: la carta no se descarta al desplazar, y se dice por qué tarjeta
// se va.
import 'package:conocimiento_app_mobile/screens/match_screen.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_uso.dart';

List<SemanticsNode> _nodos(WidgetTester t) {
  final todos = <SemanticsNode>[];
  void mira(SemanticsNode n) {
    todos.add(n);
    n.visitChildren((c) {
      mira(c);
      return true;
    });
  }

  // ignore: deprecated_member_use
  mira(t.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!);
  return todos;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('desplazar sobre la carta no la descarta', (t) async {
    final h = t.ensureSemantics();
    pantalla(t, tamano: movil);
    final m = montaje();
    await t.pumpWidget(m.pestana(const MatchScreen()));
    await asentar(t);
    for (final n in _nodos(t)) {
      if (n.getSemanticsData().hasAction(SemanticsAction.scrollLeft)) {
        n.owner!.performAction(n.id, SemanticsAction.scrollLeft);
        break;
      }
    }
    await asentar(t);
    expect(m.api.llamadas.where((l) => l.startsWith('descartar')), isEmpty);
    h.dispose();
  });

  testWidgets('al pasar de tarjeta, se anuncia', (t) async {
    final h = t.ensureSemantics();
    pantalla(t, tamano: movil);
    await abre(t, montaje());
    await toca(t, k('pildora_siguiente'));
    final vivos = [
      for (final n in _nodos(t))
        if (n.getSemanticsData().flagsCollection.isLiveRegion)
          n.getSemanticsData().label,
    ];
    expect(vivos, isNotEmpty);
    h.dispose();
  });

  testWidgets('no lee «Toca donde quieras para seguir»', (t) async {
    final h = t.ensureSemantics();
    pantalla(t, tamano: movil);
    final m = montaje();
    m.api.pildorasDadas = {3: pildoraPorPasos()};
    await abre(t, m);
    await toca(t, k('pildora_siguiente'));
    expect(
      find.bySemanticsLabel((await textos()).pildoraTocaParaSeguir),
      findsNothing,
    );
    h.dispose();
  });
}
