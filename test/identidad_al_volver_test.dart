import 'dart:async';

import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/services/identidad_al_volver.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

void main() {
  testWidgets('al volver a la app se vuelve a leer lo puesto', (tester) async {
    final m = Montaje();
    await tester.pumpWidget(m.app(const HomeShell()));
    await asentar(tester);
    // Al arrancar ya lo ha leído el splash o el login.
    expect(m.identidadesRecargadas, isEmpty);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(m.identidadesRecargadas, [7]);
  });

  test('sin usuario no pide, no se solapa y un fallo no sale', () async {
    final pedidas = <int>[];
    final espera = Completer<bool?>();
    await recargarIdentidadAlVolver(0, cargar: (id) async => true);

    final primera = recargarIdentidadAlVolver(
      7,
      cargar: (id) {
        pedidas.add(id);
        return espera.future;
      },
    );
    await recargarIdentidadAlVolver(
      7,
      cargar: (id) async {
        pedidas.add(id);
        return true;
      },
    );
    expect(pedidas, [7]);

    espera.completeError(Exception('sin red'));
    await primera;
    await recargarIdentidadAlVolver(
      7,
      cargar: (id) async {
        pedidas.add(id);
        return true;
      },
    );
    expect(pedidas, [7, 7]);
  });
}
