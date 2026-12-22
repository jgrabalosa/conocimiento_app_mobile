import 'package:conocimiento_app_mobile/widgets/brinco.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Prueba extends StatefulWidget {
  const _Prueba({this.alAparecer = false, this.reducir = false});
  final bool alAparecer;
  final bool reducir;

  @override
  State<_Prueba> createState() => _PruebaState();
}

class _PruebaState extends State<_Prueba> {
  int senal = 0;
  int saltos = 0;

  void cambiar() => setState(() => senal++);

  @override
  Widget build(BuildContext context) => MaterialApp(
    builder: (context, hijo) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: widget.reducir),
      child: hijo!,
    ),
    home: Scaffold(
      body: Brinco(
        senal: senal,
        alAparecer: widget.alAparecer,
        alSaltar: () => saltos++,
        child: const SizedBox(width: 40, height: 40),
      ),
    ),
  );
}

double _escala(WidgetTester tester) => tester
    .widget<ScaleTransition>(
      find.descendant(
        of: find.byType(Brinco, skipOffstage: false),
        matching: find.byType(ScaleTransition, skipOffstage: false),
      ),
    )
    .scale
    .value;

void main() {
  testWidgets('con alAparecer salta al montarse y vuelve a 1', (tester) async {
    await tester.pumpWidget(const _Prueba(alAparecer: true));
    await tester.pump(const Duration(milliseconds: 170));
    expect(_escala(tester), greaterThan(1.1));
    await tester.pump(Brinco.duracion);
    expect(_escala(tester), 1);
    final s = tester.state<_PruebaState>(find.byType(_Prueba));
    expect(s.saltos, 1);
  });

  testWidgets('sin alAparecer y sin cambiar la señal, no se mueve', (
    tester,
  ) async {
    await tester.pumpWidget(const _Prueba());
    await tester.pump(const Duration(milliseconds: 170));
    expect(_escala(tester), 1);
    expect(tester.state<_PruebaState>(find.byType(_Prueba)).saltos, 0);
  });

  testWidgets('al cambiar la señal salta y llama una vez', (tester) async {
    await tester.pumpWidget(const _Prueba());
    final s = tester.state<_PruebaState>(find.byType(_Prueba));
    s.cambiar();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 170));
    expect(_escala(tester), greaterThan(1.1));
    await tester.pump(Brinco.duracion);
    expect(_escala(tester), 1);
    expect(s.saltos, 1);
  });

  testWidgets('con reducir movimiento no se mueve pero llama', (tester) async {
    await tester.pumpWidget(const _Prueba(reducir: true));
    final s = tester.state<_PruebaState>(find.byType(_Prueba));
    s.cambiar();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 170));
    expect(_escala(tester), 1);
    expect(s.saltos, 1);
  });

  testWidgets('tapado espera al pop y entonces salta una vez', (tester) async {
    await tester.pumpWidget(const _Prueba());
    final s = tester.state<_PruebaState>(find.byType(_Prueba));
    final navegador = tester.state<NavigatorState>(find.byType(Navigator));
    navegador.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('x'))),
    );
    await tester.pumpAndSettle();
    s.cambiar();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 170));
    expect(s.saltos, 0);
    expect(_escala(tester), 1);
    navegador.pop();
    // La transición de salida dura 300 ms; el brinco empieza al acabar.
    var maximo = 1.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 25));
      final e = _escala(tester);
      if (e > maximo) maximo = e;
    }
    expect(maximo, greaterThan(1.1));
    expect(s.saltos, 1);
  });
}
