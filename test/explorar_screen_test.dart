import 'package:conocimiento_app_mobile/models/categoria_conocimiento.dart';
import 'package:conocimiento_app_mobile/screens/explorar_screen.dart';
import 'package:conocimiento_app_mobile/screens/match_screen.dart';
import 'package:conocimiento_app_mobile/screens/ruta_screen.dart';
import 'package:conocimiento_app_mobile/widgets/error_carga.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

Finder _clave(String c) => find.byKey(ValueKey(c));

/// Las tres ramas con su orden, dadas al revés.
List<CategoriaConocimiento> _ramasAlReves() => [
  CategoriaConocimiento(
    categoriaId: 3,
    nombre: 'Productividad',
    descripcion: 'Hacer más con menos ruido.',
    orden: 3,
  ),
  CategoriaConocimiento(categoriaId: 2, nombre: 'Filosofía', orden: 2),
  CategoriaConocimiento(categoriaId: 1, nombre: 'Mente', orden: 1),
];

Future<Montaje> _abrir(
  WidgetTester tester, {
  bool activa = true,
  Montaje? montaje,
  void Function(Montaje)? preparar,
}) async {
  pantalla(tester, tamano: const Size(400, 2400));
  final m = montaje ?? Montaje();
  m.api.categoriasDadas = _ramasAlReves();
  m.api.rutasDadas = [
    rutaPrueba(id: 3, ramaId: 1),
    rutaPrueba(id: 4, ramaId: 3),
  ];
  preparar?.call(m);
  await tester.pumpWidget(m.pestana(ExplorarScreen(activa: activa)));
  await asentar(tester);
  return m;
}

void main() {
  testWidgets('las ramas por orden y cada ruta bajo la suya', (tester) async {
    await _abrir(tester);
    final mente = tester.getTopLeft(find.text('Mente')).dy;
    final filo = tester.getTopLeft(find.text('Filosofía')).dy;
    final prod = tester.getTopLeft(find.text('Productividad')).dy;
    expect(mente < filo && filo < prod, isTrue);
    final r3 = tester.getTopLeft(_clave('ruta_3')).dy;
    final r4 = tester.getTopLeft(_clave('ruta_4')).dy;
    expect(r3 > mente && r3 < filo, isTrue);
    expect(r4 > prod, isTrue);
  });

  testWidgets('una rama sin rutas lo dice', (tester) async {
    await _abrir(tester);
    final t = await textos();
    expect(find.text(t.explorarRamaVacia), findsOneWidget);
    expect(find.text(t.explorarAyuda), findsOneWidget);
  });

  testWidgets('una ruta de una rama desconocida no sale ni rompe', (
    tester,
  ) async {
    await _abrir(
      tester,
      preparar: (m) => m.api.rutasDadas = [
        rutaPrueba(id: 3, ramaId: 1),
        rutaPrueba(id: 9, ramaId: 99),
      ],
    );
    expect(_clave('ruta_3'), findsOneWidget);
    expect(_clave('ruta_9'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin ninguna ruta, el vacío', (tester) async {
    await _abrir(tester, preparar: (m) => m.api.rutasDadas = []);
    final t = await textos();
    expect(find.text(t.explorarVacioTitulo), findsOneWidget);
  });

  testWidgets('«explorar_match» abre Match', (tester) async {
    await _abrir(tester);
    expect(find.byType(MatchScreen), findsNothing);
    await tester.tap(_clave('explorar_match'));
    await asentar(tester);
    expect(find.byType(MatchScreen), findsOneWidget);
  });

  testWidgets('«explorar_match» abre Match también sin rutas', (tester) async {
    await _abrir(tester, preparar: (m) => m.api.rutasDadas = []);
    await tester.tap(_clave('explorar_match'));
    await asentar(tester);
    expect(find.byType(MatchScreen), findsOneWidget);
  });

  testWidgets('una ruta completa dice «Ruta completa»', (tester) async {
    await _abrir(
      tester,
      preparar: (m) =>
          m.api.rutasDadas = [rutaPrueba(id: 3, hechas: 6, total: 6)],
    );
    final t = await textos();
    expect(find.text(t.rutaCompleta), findsOneWidget);
  });

  testWidgets('tocar una ruta abre RutaScreen con su id', (tester) async {
    final m = await _abrir(
      tester,
      preparar: (m) => m.api.rutaDada = rutaDetallePrueba(),
    );
    await tester.tap(_clave('ruta_3'));
    await asentar(tester);
    expect(find.byType(RutaScreen), findsOneWidget);
    expect(m.api.llamadas, contains('ruta 3'));
  });

  testWidgets('pide categorías y rutas a la vez, una vez', (tester) async {
    final m = await _abrir(tester);
    expect(m.api.llamadas.where((c) => c == 'categorias').length, 1);
    expect(m.api.llamadas.where((c) => c.startsWith('rutas')).length, 1);
  });

  group('recarga', () {
    testWidgets('avisarCambio recarga a la vista, sin rueda', (tester) async {
      final m = await _abrir(tester);
      m.api.rutasDadas = [rutaPrueba(id: 3), rutaPrueba(id: 5, ramaId: 2)];
      m.servicios.avisarCambio();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await asentar(tester);
      expect(_clave('ruta_5'), findsOneWidget);
    });

    testWidgets('con activa: false no pide nada', (tester) async {
      final m = await _abrir(tester, activa: false);
      final antes = m.api.llamadas.length;
      m.servicios.avisarCambio();
      await asentar(tester);
      expect(m.api.llamadas.length, antes);
    });

    testWidgets('al pasar a activa recarga', (tester) async {
      final m = await _abrir(tester, activa: false);
      final antes = m.api.llamadas.length;
      await tester.pumpWidget(m.pestana(const ExplorarScreen(activa: true)));
      await asentar(tester);
      expect(m.api.llamadas.length, greaterThan(antes));
    });

    testWidgets('si falla después, se queda lo de antes', (tester) async {
      final m = await _abrir(tester);
      m.api.errores['rutas'] = sinRed;
      m.servicios.avisarCambio();
      await asentar(tester);
      expect(_clave('ruta_3'), findsOneWidget);
      expect(find.byType(ErrorCarga), findsNothing);
    });
  });

  testWidgets('sin red: ErrorCarga y «Reintentar» recupera', (tester) async {
    final m = await _abrir(
      tester,
      preparar: (m) => m.api.errores['categorias'] = sinRed,
    );
    final t = await textos();
    expect(find.byType(ErrorCarga), findsOneWidget);
    m.api.errores.clear();
    await tester.tap(find.text(t.errorReintentar));
    await asentar(tester);
    expect(_clave('ruta_3'), findsOneWidget);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('recorrida entera: $identidad ×$letra a 320', (tester) async {
        pantalla(tester, identidad: identidad, letra: letra);
        final m = Montaje();
        m.api.categoriasDadas = _ramasAlReves();
        m.api.rutasDadas = [
          rutaPrueba(id: 3, ramaId: 1),
          rutaPrueba(id: 4, ramaId: 1, hechas: 6),
        ];
        await tester.pumpWidget(m.pestana(const ExplorarScreen(activa: true)));
        await asentar(tester);
        for (var i = 0; i < 10; i++) {
          await tester.drag(find.byType(ListView), const Offset(0, -300));
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
