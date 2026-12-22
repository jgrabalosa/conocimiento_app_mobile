import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/theme/icono_rama.dart';
import 'package:conocimiento_app_mobile/widgets/fila_pildora.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

Future<void> _montar(
  WidgetTester tester,
  PildoraResumen p, {
  bool conRama = false,
  bool suelta = true,
  Widget? accion,
}) async {
  pantalla(tester);
  final m = Montaje();
  await tester.pumpWidget(
    m.pestana(
      FilaPildora(
        pildora: p,
        alTocar: () {},
        conRama: conRama,
        suelta: suelta,
        accion: accion,
      ),
    ),
  );
  await asentar(tester);
}

void main() {
  testWidgets('el cuadro lleva el icono y el color de su rama', (tester) async {
    await _montar(tester, resumenPrueba());
    expect(find.byIcon(iconoDeRama('mente')), findsOneWidget);
    final cuadro = tester.widget<Material>(
      find.byKey(const ValueKey('fila_cuadro')),
    );
    final esperado = colorDeRama(
      tester.element(find.byKey(const ValueKey('fila_cuadro'))),
      ramaPrueba.color,
    );
    expect(cuadro.color, esperado);
    expect(tester.getSize(find.byKey(const ValueKey('fila_cuadro'))).width, 48);
    final icono = tester.widget<Icon>(find.byIcon(iconoDeRama('mente')));
    expect(contraste(icono.color!, esperado), greaterThanOrEqualTo(3));
  });

  testWidgets('ya no hay icono de estado', (tester) async {
    for (final e in EstadoPildora.values) {
      await _montar(tester, resumenPrueba(estado: e));
      expect(find.byIcon(LucideIcons.circleCheckBig), findsNothing);
      expect(find.byIcon(LucideIcons.bookmarkPlus), findsNothing);
      expect(find.byIcon(LucideIcons.lock), findsNothing);
    }
  });

  testWidgets('el detalle son los minutos; faltaReto lo dice en su color', (
    tester,
  ) async {
    await _montar(tester, resumenPrueba());
    final t = await textos();
    expect(find.text(t.pildoraMinutos(2)), findsOneWidget);

    await _montar(
      tester,
      resumenPrueba(estado: EstadoPildora.faltaReto),
      conRama: true,
    );
    final texto = tester.widget<Text>(find.text(t.estadoFaltaReto));
    expect(
      texto.style?.color,
      tokens(tester.element(find.text(t.estadoFaltaReto))).pointsText,
    );
    expect(find.text(t.pildoraMinutos(2)), findsNothing);
  });

  testWidgets('TalkBack sigue oyendo el estado', (tester) async {
    final t = await textos();
    final casos = {
      EstadoPildora.nueva: t.pildoraMinutos(2),
      EstadoPildora.enCola: t.estadoEnCola,
      EstadoPildora.faltaReto: t.estadoFaltaReto,
      EstadoPildora.hecha: t.estadoHecha,
      EstadoPildora.bloqueada: t.estadoBloqueada,
    };
    for (final e in casos.entries) {
      final asa = tester.ensureSemantics();
      await _montar(tester, resumenPrueba(estado: e.key));
      expect(
        find.bySemanticsLabel('Por qué bostezan las farolas, ${e.value}'),
        findsOneWidget,
        reason: e.key.name,
      );
      asa.dispose();
    }
  });

  testWidgets('conRama pone la rama delante', (tester) async {
    await _montar(tester, resumenPrueba(), conRama: true);
    final t = await textos();
    expect(find.text('Mente · ${t.pildoraMinutos(2)}'), findsOneWidget);
  });

  testWidgets('sin conRama no sale la rama', (tester) async {
    await _montar(tester, resumenPrueba());
    expect(find.textContaining('Mente'), findsNothing);
  });

  testWidgets('suelta: false no pinta su superficie', (tester) async {
    await _montar(tester, resumenPrueba());
    expect(find.byType(SuperficieIdentidad), findsOneWidget);
    await _montar(tester, resumenPrueba(), suelta: false);
    expect(find.byType(SuperficieIdentidad), findsNothing);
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
