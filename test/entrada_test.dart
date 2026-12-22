import 'dart:async';

import 'package:conocimiento_app_mobile/services/entrada.dart';
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // El catálogo, roto: la elección del core se queda en su error sin salida.
  http.runWithClient(
    () => ApiServiceCore.cliente,
    () => MockClient((_) async => http.Response('', 500)),
  );
  const conIdentidad = {
    'equipado': true,
    'producto': {'codigo': 'TEMA_DULCE'},
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'token': 'tok'});
    Equipamiento.reiniciarParaTest();
  });
  tearDown(Equipamiento.reiniciarParaTest);

  Future<Future<void> Function()> montar(WidgetTester tester) async {
    late BuildContext contexto;
    await tester.pumpWidget(
      Montaje().pestana(
        Builder(
          builder: (c) {
            contexto = c;
            return const Text('fin');
          },
        ),
      ),
    );
    return () => ofrecerIdentidadSiFalta(contexto, 7);
  }

  testWidgets('sin identidad la ofrece tres veces, y «Ahora no» siempre sale', (
    tester,
  ) async {
    pantalla(tester);
    var pedidos = 0;
    Equipamiento.obtenerInventario = (_) async {
      pedidos++;
      return [];
    };
    final ofrecer = await montar(tester);
    for (var i = 0; i < 3; i++) {
      var vuelto = false;
      unawaited(ofrecer().then((_) => vuelto = true));
      await asentar(tester);
      expect(find.byType(EleccionIdentidadScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('identidad_ahora_no')));
      await asentar(tester);
      expect(vuelto, isTrue);
      expect(find.text('fin'), findsOneWidget);
    }
    await ofrecer();
    await asentar(tester);
    expect(find.byType(EleccionIdentidadScreen), findsNothing);
    expect(pedidos, 3);
  });

  testWidgets('con identidad no pregunta', (tester) async {
    pantalla(tester);
    Equipamiento.obtenerInventario = (_) async => [conIdentidad];
    await (await montar(tester))();
    await asentar(tester);
    expect(find.byType(EleccionIdentidadScreen), findsNothing);
  });

  testWidgets('sin red no molesta y lo deja para otro día', (tester) async {
    pantalla(tester);
    Equipamiento.obtenerInventario = (_) async => throw sinRed;
    final ofrecer = await montar(tester);
    await ofrecer();
    await asentar(tester);
    expect(find.byType(EleccionIdentidadScreen), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('${claveIdentidadOfrecida}7'), isNull);
    // Suelta el reintento que el core deja programado.
    Equipamiento.reiniciarParaTest();
  });
}
