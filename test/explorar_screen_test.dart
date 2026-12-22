import 'package:conocimiento_app_mobile/models/categoria_conocimiento.dart';
import 'package:conocimiento_app_mobile/screens/explorar_screen.dart';
import 'package:conocimiento_app_mobile/screens/match_screen.dart';
import 'package:conocimiento_app_mobile/screens/ruta_screen.dart';
import 'package:conocimiento_app_mobile/theme/icono_rama.dart';
import 'package:conocimiento_app_mobile/widgets/error_carga.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

Finder _clave(String c) => find.byKey(ValueKey(c));

/// Las tres ramas con su orden, dadas al revés.
List<CategoriaConocimiento> _ramasAlReves() => [
  CategoriaConocimiento(
    categoriaId: 3,
    codigo: 'productividad',
    nombre: 'Productividad',
    descripcion: 'Hacer más con menos ruido.',
    orden: 3,
  ),
  CategoriaConocimiento(
    categoriaId: 2,
    codigo: 'filosofia',
    nombre: 'Filosofía',
    orden: 2,
  ),
  CategoriaConocimiento(
    categoriaId: 1,
    codigo: 'mente',
    nombre: 'Mente',
    orden: 1,
  ),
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
  testWidgets('de arriba abajo: título, «Elegir al vuelo» y «Rutas»', (
    tester,
  ) async {
    await _abrir(tester);
    final t = await textos();
    final titulo = tester.getTopLeft(find.text(t.navExplorar)).dy;
    final vuelo = tester.getTopLeft(find.text(t.explorarVueloTitulo)).dy;
    final rutas = tester.getTopLeft(find.text(t.explorarRutas)).dy;
    final primera = tester.getTopLeft(_clave('ruta_3')).dy;
    expect(titulo < vuelo && vuelo < rutas && rutas < primera, isTrue);
    expect(find.text(t.explorarVueloTexto), findsOneWidget);
  });

  testWidgets('las rutas, por el orden de su rama y luego como vienen', (
    tester,
  ) async {
    await _abrir(
      tester,
      preparar: (m) => m.api.rutasDadas = [
        rutaPrueba(id: 3, ramaId: 3),
        rutaPrueba(id: 4, ramaId: 1),
        rutaPrueba(id: 5, ramaId: 2),
        rutaPrueba(id: 6, ramaId: 1),
      ],
    );
    final y = [
      for (final id in [4, 6, 5, 3]) tester.getTopLeft(_clave('ruta_$id')).dy,
    ];
    expect(y[0] < y[1] && y[1] < y[2] && y[2] < y[3], isTrue);
  });

  testWidgets('cada ruta lleva el nombre de su rama, sin cabeceras', (
    tester,
  ) async {
    await _abrir(tester);
    for (final (id, rama) in [(3, 'Mente'), (4, 'Productividad')]) {
      expect(
        find.descendant(of: _clave('ruta_$id'), matching: find.text(rama)),
        findsOneWidget,
      );
    }
    // «Filosofía» no tiene rutas y no sale.
    expect(find.text('Filosofía'), findsNothing);
    expect(find.text('Hacer más con menos ruido.'), findsNothing);
  });

  testWidgets('sin empezar lo dice, con 1 y con 12; empezada, la barra', (
    tester,
  ) async {
    await _abrir(
      tester,
      preparar: (m) => m.api.rutasDadas = [
        rutaPrueba(id: 3, hechas: 0, total: 1),
        rutaPrueba(id: 4, hechas: 0, total: 12),
        rutaPrueba(id: 5, hechas: 2, total: 6),
      ],
    );
    expect(find.text('1 píldora, sin empezar'), findsOneWidget);
    expect(find.text('12 píldoras, sin empezar'), findsOneWidget);
    expect(find.text('0 de 12'), findsNothing);
    expect(find.text('2 de 6'), findsOneWidget);
  });

  testWidgets('la tarjeta de Elegir al vuelo lleva tres portadas', (
    tester,
  ) async {
    await _abrir(tester);
    final iconos = find.descendant(
      of: find.byType(SuperficieIdentidad),
      matching: find.byType(Icon),
    );
    // El de la portada de delante (la primera rama) y el del botón.
    expect(iconos, findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(SuperficieIdentidad),
        matching: find.byIcon(iconoDeRama('mente')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('con letra grande el abanico se esconde', (tester) async {
    pantalla(tester, letra: 2, tamano: const Size(400, 2400));
    final m = Montaje();
    m.api.categoriasDadas = _ramasAlReves();
    m.api.rutasDadas = [rutaPrueba(id: 3, ramaId: 1, hechas: 0)];
    await tester.pumpWidget(m.pestana(const ExplorarScreen(activa: true)));
    await asentar(tester);
    expect(
      find.descendant(
        of: find.byType(SuperficieIdentidad),
        matching: find.byType(Icon),
      ),
      findsOneWidget, // solo el del botón
    );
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
    expect(find.text(t.explorarVueloTitulo), findsOneWidget);
    expect(_clave('explorar_match'), findsOneWidget);
    expect(find.text(t.explorarRutas), findsNothing);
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
