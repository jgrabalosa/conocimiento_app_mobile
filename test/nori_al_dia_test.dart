import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/widgets/fin_pildora.dart';
import 'package:conocimiento_app_mobile/widgets/nori_dice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

String? _fase(WidgetTester tester) =>
    tester.widget<MascotaAnimadaViva>(find.byType(MascotaAnimadaViva)).fase;

void main() {
  tearDown(() => faseMascotaNotifier.value = null);

  group('Nori cambia de fase sin salir de la pantalla', () {
    final pantallas = <String, Widget>{
      'en su bocadillo': const NoriDice(texto: 'Hola'),
      'en el fin de la píldora': FinPildora(
        titulo: 'Hecha',
        acento: Colors.teal,
        alOtra: () {},
        alBiblioteca: () {},
      ),
    };
    for (final MapEntry(:key, :value) in pantallas.entries) {
      testWidgets(key, (tester) async {
        faseMascotaNotifier.value = 'HUEVO';
        await tester.pumpWidget(Montaje().pestana(value));
        await tester.pump();
        expect(_fase(tester), 'HUEVO');

        faseMascotaNotifier.value = 'CRIA';
        await tester.pump();
        expect(_fase(tester), 'CRIA');
      });
    }
  });

  testWidgets('el cuarto se precarga una vez por usuario, con Nori ya leído', (
    tester,
  ) async {
    final m = Montaje();
    await tester.pumpWidget(m.app(const HomeShell()));
    await asentar(tester);
    expect(m.cuartosPrecargados.map((c) => c.$1), [7]);
    expect(m.cuartosPrecargados.single.$2, [7]);

    // Se junta con otra cuenta: es otro cuarto. Con la misma, no se repite.
    m.usuario = 9;
    m.servicios.avisarCuentaGuardada();
    await asentar(tester);
    m.servicios.avisarCuentaGuardada();
    await asentar(tester);
    expect(m.cuartosPrecargados.map((c) => c.$1), [7, 9]);
  });

  group('el shell vuelve a leer a Nori', () {
    testWidgets('cuando se gana algo', (tester) async {
      final m = Montaje();
      await tester.pumpWidget(m.app(const HomeShell()));
      await asentar(tester);
      expect(m.mascotasPedidas, [7]);

      // Lo que avisan la píldora y los retos al cobrar un premio.
      solicitarRefrescoMascota();
      await tester.pump();
      expect(m.mascotasPedidas, [7, 7]);

      // Desmontado, ya no escucha.
      await tester.pumpWidget(const SizedBox());
      solicitarRefrescoMascota();
      await tester.pump();
      expect(m.mascotasPedidas, [7, 7]);
    });

    testWidgets('al volver a primer plano', (tester) async {
      final m = Montaje();
      await tester.pumpWidget(m.app(const HomeShell()));
      await asentar(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(m.mascotasPedidas, [7, 7]);
    });
  });
}
