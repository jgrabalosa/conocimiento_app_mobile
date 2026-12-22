import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/widgets/fila_pildora.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'montaje.dart';

Future<int> _montar(
  WidgetTester tester,
  PildoraResumen p, {
  bool conRama = false,
  Widget? accion,
}) async {
  pantalla(tester);
  final m = Montaje();
  var toques = 0;
  await tester.pumpWidget(
    m.pestana(
      FilaPildora(
        pildora: p,
        alTocar: () => toques++,
        conRama: conRama,
        accion: accion,
      ),
    ),
  );
  await asentar(tester);
  return toques;
}

void main() {
  final casos = <EstadoPildora, (IconData, String Function(dynamic))>{
    EstadoPildora.nueva: (LucideIcons.circle, (t) => t.pildoraMinutos(2)),
    EstadoPildora.enCola: (LucideIcons.bookmarkPlus, (t) => t.estadoEnCola),
    EstadoPildora.faltaReto: (
      LucideIcons.circleAlert,
      (t) => t.estadoFaltaReto,
    ),
    EstadoPildora.hecha: (LucideIcons.circleCheckBig, (t) => t.estadoHecha),
    EstadoPildora.bloqueada: (LucideIcons.lock, (t) => t.estadoBloqueada),
  };

  for (final e in casos.entries) {
    testWidgets('el estado ${e.key.name} lleva su icono y su texto', (
      tester,
    ) async {
      await _montar(tester, resumenPrueba(estado: e.key));
      final t = await textos();
      expect(find.byIcon(e.value.$1), findsOneWidget);
      expect(find.text(e.value.$2(t)), findsOneWidget);
      expect(find.text('Por qué bostezan las farolas'), findsOneWidget);
    });
  }

  testWidgets('conRama pone la rama delante', (tester) async {
    await _montar(tester, resumenPrueba(), conRama: true);
    final t = await textos();
    expect(find.text('Mente · ${t.pildoraMinutos(2)}'), findsOneWidget);
  });

  testWidgets('sin conRama no sale la rama', (tester) async {
    await _montar(tester, resumenPrueba());
    expect(find.textContaining('Mente'), findsNothing);
  });

  testWidgets('tocar la fila avisa; la acción no dispara alTocar', (
    tester,
  ) async {
    pantalla(tester);
    final m = Montaje();
    var filas = 0;
    var acciones = 0;
    await tester.pumpWidget(
      m.pestana(
        FilaPildora(
          pildora: resumenPrueba(),
          alTocar: () => filas++,
          accion: IconButton(
            key: const ValueKey('accion'),
            icon: const Icon(LucideIcons.x),
            onPressed: () => acciones++,
          ),
        ),
      ),
    );
    await asentar(tester);
    await tester.tap(find.byKey(const ValueKey('accion')));
    await tester.pump();
    expect((filas, acciones), (0, 1));
    await tester.tap(find.text('Por qué bostezan las farolas'));
    await tester.pump();
    expect((filas, acciones), (1, 1));
  });
}
