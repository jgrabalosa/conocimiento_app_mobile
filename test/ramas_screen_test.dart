import 'package:conocimiento_app_mobile/models/preferencia_categoria.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/ramas_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

const _si = ValueKey('interes_QUIERE');
const _no = ValueKey('interes_NO_QUIERE');

Finder _en(int id, ValueKey<String> clave) => find.descendant(
  of: find.byKey(ValueKey('rama_$id')),
  matching: find.byKey(clave),
);

ElevatedButton _boton(WidgetTester tester) =>
    tester.widget<ElevatedButton>(find.byKey(const ValueKey('ramas_guardar')));

Future<Montaje> _montar(
  WidgetTester tester, {
  bool editar = false,
  List<PreferenciaCategoria> elegidas = const [],
}) async {
  final m = Montaje();
  m.api.categoriasDadas = categoriasPrueba;
  m.api.preferenciasDadas = elegidas;
  await tester.pumpWidget(m.app(RamasScreen(editar: editar)));
  await asentar(tester);
  return m;
}

Future<void> _toca(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await asentar(tester);
}

void main() {
  testWidgets('todo en Neutral con el botón desactivado; Sí lo activa y '
      'quitar el único Sí lo desactiva', (tester) async {
    await _montar(tester);
    expect(_boton(tester).onPressed, isNull);
    await _toca(tester, _en(1, _si));
    expect(_boton(tester).onPressed, isNotNull);
    await _toca(tester, _en(1, const ValueKey('interes_NEUTRAL')));
    expect(_boton(tester).onPressed, isNull);
  });

  testWidgets('guarda la lista entera y va a HomeShell sin preguntar nada', (
    tester,
  ) async {
    final m = await _montar(tester);
    await _toca(tester, _en(1, _si));
    await _toca(tester, _en(3, _no));
    await _toca(tester, find.byKey(const ValueKey('ramas_guardar')));

    expect(m.api.preferenciasGuardadas, hasLength(1));
    final lista = m.api.preferenciasGuardadas.single;
    expect(lista.map((p) => p.categoriaId), [1, 2, 3]);
    expect(lista.map((p) => p.estado), ['QUIERE', 'NEUTRAL', 'NO_QUIERE']);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(tester.widget<HomeShell>(find.byType(HomeShell)).abrirPrimera, true);
    expect(m.preguntasComoNosConociste, 0);
    expect(m.identidadesOfrecidas, isEmpty);
  });

  testWidgets('con error avisa y lo marcado sigue', (tester) async {
    final m = await _montar(tester);
    m.api.errores['guardarPreferencias'] = sinRed;
    await _toca(tester, _en(2, _si));
    await _toca(tester, find.byKey(const ValueKey('ramas_guardar')));

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);
    expect(_boton(tester).onPressed, isNotNull);
    // Se puede volver a pulsar y entonces sí guarda (el aviso, fuera de en medio).
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .removeCurrentSnackBar();
    await asentar(tester);
    m.api.errores.remove('guardarPreferencias');
    await _toca(tester, find.byKey(const ValueKey('ramas_guardar')));
    expect(m.api.preferenciasGuardadas.single[1].estado, 'QUIERE');
  });

  testWidgets('dos toques seguidos, un solo guardado', (tester) async {
    final m = await _montar(tester);
    await _toca(tester, _en(1, _si));
    final boton = find.byKey(const ValueKey('ramas_guardar'));
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.tap(boton, warnIfMissed: false);
    await asentar(tester);
    expect(m.api.preferenciasGuardadas, hasLength(1));
  });

  testWidgets('al editar sale lo elegido y guardar cierra con true', (
    tester,
  ) async {
    final m = Montaje();
    m.api.categoriasDadas = categoriasPrueba;
    m.api.preferenciasDadas = [
      PreferenciaCategoria(
        categoriaId: 2,
        nombre: 'Filosofía',
        estado: 'QUIERE',
      ),
    ];
    Object? resultado;
    await tester.pumpWidget(
      m.app(
        Builder(
          builder: (c) => TextButton(
            onPressed: () async => resultado = await Navigator.push<bool>(
              c,
              MaterialPageRoute(
                builder: (_) => const RamasScreen(editar: true),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await asentar(tester);

    expect(_boton(tester).onPressed, isNotNull);
    await _toca(tester, find.byKey(const ValueKey('ramas_guardar')));
    expect(resultado, true);
    expect(m.api.preferenciasGuardadas.single[1].estado, 'QUIERE');
    expect(m.preguntasComoNosConociste, 0);
    expect(m.identidadesOfrecidas, isEmpty);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('$identidad con letra ×$letra a 320 sin desbordes', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: letra);
        await _montar(tester);
        expect(tester.takeException(), isNull);
        final boton = tester.getRect(
          find.byKey(const ValueKey('ramas_guardar')),
        );
        expect(boton.bottom, lessThanOrEqualTo(640));
        expect(boton.right, lessThanOrEqualTo(320));
      });
    }
  }
}
