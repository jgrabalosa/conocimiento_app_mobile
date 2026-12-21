import 'package:conocimiento_app_mobile/models/pestana.dart';
import 'package:conocimiento_app_mobile/services/servicios_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

void main() {
  test('avisarCambio sube el contador y avisa', () {
    final s = Montaje().servicios;
    var oidos = 0;
    s.cambios.addListener(() => oidos++);
    expect(s.cambios.value, 0);
    s.avisarCambio();
    s.avisarCambio();
    expect(s.cambios.value, 2);
    expect(oidos, 2);
  });

  test('pedirPestana y soltarPestanaPedida', () {
    final s = Montaje().servicios;
    expect(s.pestanaPedida.value, isNull);
    s.pedirPestana(PestanaConocimiento.biblioteca);
    expect(s.pestanaPedida.value, PestanaConocimiento.biblioteca);
    s.soltarPestanaPedida();
    expect(s.pestanaPedida.value, isNull);
  });

  test('avisarCuentaGuardada sube', () {
    final s = Montaje().servicios;
    s.avisarCuentaGuardada();
    expect(s.cuentaGuardada.value, 1);
  });

  test('el Montaje lee usuario y ahora en cada llamada', () async {
    final m = Montaje();
    expect(await m.servicios.usuarioActual(), 7);
    m.usuario = null;
    expect(await m.servicios.usuarioActual(), isNull);
    m.ahora = DateTime.utc(2027, 1, 2);
    expect(m.servicios.ahora(), DateTime.utc(2027, 1, 2));
    expect(m.servicios.nuevaClave(), 'clave-1');
    expect(m.servicios.nuevaClave(), 'clave-2');
    final indices = [0, 1, 2];
    m.servicios.barajar(indices);
    expect(indices, [2, 1, 0]);
  });

  testWidgets('AmbitoConocimiento.de devuelve los servicios del Montaje', (
    tester,
  ) async {
    pantalla(tester);
    final m = Montaje();
    ServiciosConocimiento? visto;
    await tester.pumpWidget(
      m.app(
        Builder(
          builder: (context) {
            visto = AmbitoConocimiento.de(context);
            return const SizedBox();
          },
        ),
      ),
    );
    await asentar(tester);
    expect(visto, same(m.servicios));
    expect((await textos()).localeName, 'es');
  });

  testWidgets('pestana monta el hijo dentro de un Scaffold', (tester) async {
    pantalla(tester, identidad: identidadesPrueba[1], letra: 2);
    final m = Montaje();
    await tester.pumpWidget(m.pestana(const Text('hola')));
    await asentar(tester);
    expect(find.text('hola'), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets);
  });
}
