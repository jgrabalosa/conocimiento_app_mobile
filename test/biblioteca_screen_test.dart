import 'dart:async';

import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/screens/biblioteca_screen.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/widgets/error_carga.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'montaje.dart';

/// Una API cuyas respuestas se completan a mano.
class _ApiLenta extends ApiFalsa {
  Completer<List<PildoraResumen>>? colaEspera;
  final List<Completer<List<PildoraResumen>>> colecciones = [];
  bool coleccionLenta = false;
  Completer<void>? guardarEspera;

  @override
  Future<List<PildoraResumen>> cola() {
    final c = colaEspera;
    if (c == null) return super.cola();
    llamadas.add('cola');
    return c.future;
  }

  @override
  Future<List<PildoraResumen>> coleccion({
    int? categoriaId,
    EstadoColeccion? estado,
  }) {
    if (!coleccionLenta) {
      return super.coleccion(categoriaId: categoriaId, estado: estado);
    }
    llamadas.add('coleccion ${categoriaId ?? '-'} ${estado?.name}');
    final c = Completer<List<PildoraResumen>>();
    colecciones.add(c);
    return c.future;
  }

  @override
  Future<void> guardar(int id, bool guardar) async {
    final c = guardarEspera;
    if (c == null) return super.guardar(id, guardar);
    llamadas.add('guardar $id $guardar');
    await c.future;
  }
}

final _pestanaParaLeer = find.byKey(
  const ValueKey('biblioteca_pestana_para_leer'),
);
final _pestanaLeidas = find.byKey(const ValueKey('biblioteca_pestana_leidas'));
final _pestanaGuardadas = find.byKey(
  const ValueKey('biblioteca_pestana_guardadas'),
);

int _pedidas(ApiFalsa api, String inicio) =>
    api.llamadas.where((l) => l.startsWith(inicio)).length;

void main() {
  late Montaje m;

  setUp(() {
    m = Montaje();
    m.api.colaDada = [resumenPrueba(id: 5, titulo: 'Una de la cola')];
    m.api.categoriasDadas = categoriasPrueba;
    m.api.pildorasDadas = {3: pildoraPrueba()};
  });

  Future<void> montar(WidgetTester tester, {bool activa = true}) async {
    await tester.pumpWidget(m.pestana(BibliotecaScreen(activa: activa)));
    await asentar(tester);
  }

  testWidgets(
    'con algo en la cola abre en «Para leer» y no pide la colección',
    (tester) async {
      await montar(tester);

      expect(find.text('Una de la cola'), findsOneWidget);
      expect(_pedidas(m.api, 'coleccion'), 0);
    },
  );

  testWidgets('con la cola vacía abre en «Leídas»', (tester) async {
    m.api.colaDada = [];
    m.api.coleccionDada = [resumenPrueba(id: 7, titulo: 'Ya leída')];
    await montar(tester);

    expect(m.api.llamadas, contains('coleccion - leida'));
    expect(find.text('Ya leída'), findsOneWidget);
  });

  testWidgets('con error en la cola, se queda en «Para leer» con ErrorCarga', (
    tester,
  ) async {
    m.api.errores['cola'] = sinRed;
    await montar(tester);

    expect(find.byType(ErrorCarga), findsOneWidget);
    expect(_pedidas(m.api, 'coleccion'), 0);
  });

  testWidgets('tocar una pestaña antes de que conteste la cola manda a la '
      'persona', (tester) async {
    final api = _ApiLenta()
      ..colaEspera = Completer()
      ..categoriasDadas = categoriasPrueba;
    final montaje = Montaje(api: api);
    await tester.pumpWidget(
      montaje.pestana(const BibliotecaScreen(activa: true)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(_pestanaGuardadas);
    await asentar(tester);
    api.colaEspera!.complete([]);
    await asentar(tester);

    expect(api.llamadas, contains('coleccion - guardada'));
    expect(api.llamadas, isNot(contains('coleccion - leida')));
    expect(find.text('Nada guardado todavía'), findsOneWidget);
  });

  testWidgets('quitar la última de «Para leer» no cambia de pestaña', (
    tester,
  ) async {
    await montar(tester);

    await tester.tap(find.byKey(const ValueKey('quitar_5')));
    await asentar(tester);

    expect(find.text('Nada por leer'), findsOneWidget);
    expect(_pedidas(m.api, 'coleccion'), 0);
  });

  testWidgets('«Leídas» y «Guardadas» piden su colección', (tester) async {
    await montar(tester);

    await tester.tap(_pestanaLeidas);
    await asentar(tester);
    expect(m.api.llamadas, contains('coleccion - leida'));

    await tester.tap(_pestanaGuardadas);
    await asentar(tester);
    expect(m.api.llamadas, contains('coleccion - guardada'));
  });

  testWidgets('el filtro de rama sigue entre pestañas y «Todas» lo quita', (
    tester,
  ) async {
    await montar(tester);
    await tester.tap(_pestanaLeidas);
    await asentar(tester);

    await tester.tap(find.byKey(const ValueKey('rama_filtro_2')));
    await asentar(tester);
    expect(m.api.llamadas, contains('coleccion 2 leida'));

    await tester.tap(_pestanaGuardadas);
    await asentar(tester);
    expect(m.api.llamadas, contains('coleccion 2 guardada'));

    await tester.tap(find.byKey(const ValueKey('rama_todas')));
    await asentar(tester);
    expect(m.api.llamadas.last, 'coleccion - guardada');
  });

  testWidgets('en «Para leer» la rama filtra sin pedir otra vez', (
    tester,
  ) async {
    await montar(tester);
    final antes = _pedidas(m.api, 'cola');

    await tester.tap(find.byKey(const ValueKey('rama_filtro_2')));
    await asentar(tester);

    expect(_pedidas(m.api, 'cola'), antes);
    expect(_pedidas(m.api, 'coleccion'), 0);
  });

  testWidgets('tocar una fila abre la píldora', (tester) async {
    m.api.coleccionDada = [resumenPrueba(id: 3, titulo: 'Para abrir')];
    await montar(tester);
    await tester.tap(_pestanaLeidas);
    await asentar(tester);

    await tester.tap(find.text('Para abrir'));
    await asentar(tester);

    expect(find.byType(PildoraScreen), findsOneWidget);
  });

  testWidgets('quitar una guardada la manda una vez y recarga', (tester) async {
    final api = _ApiLenta()
      ..categoriasDadas = categoriasPrueba
      ..coleccionDada = [resumenPrueba(id: 3, guardada: true)];
    final montaje = Montaje(api: api);
    await tester.pumpWidget(
      montaje.pestana(const BibliotecaScreen(activa: true)),
    );
    await asentar(tester);
    await tester.tap(_pestanaGuardadas);
    await asentar(tester);
    api.guardarEspera = Completer();

    final boton = find.byKey(const ValueKey('guardar_3'));
    await tester.tap(boton);
    await tester.tap(boton, warnIfMissed: false);
    await tester.pump();
    // Hasta que contesta, el icono no cambia.
    expect(find.byIcon(LucideIcons.bookmarkCheck), findsOneWidget);

    api.coleccionDada = [];
    api.guardarEspera!.complete();
    await asentar(tester);

    expect(api.llamadas.where((l) => l == 'guardar 3 false'), hasLength(1));
    expect(_pedidas(api, 'coleccion - guardada'), 2);
    expect(find.byKey(const ValueKey('coleccion_3')), findsNothing);
  });

  testWidgets('guardar con error: el icono no cambia y avisa', (tester) async {
    m.api.coleccionDada = [resumenPrueba(id: 3)];
    m.api.errores['guardar'] = sinRed;
    await montar(tester);
    await tester.tap(_pestanaLeidas);
    await asentar(tester);
    expect(find.byIcon(LucideIcons.bookmark), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('guardar_3')));
    await asentar(tester);

    expect(m.api.llamadas, contains('guardar 3 true'));
    expect(find.byIcon(LucideIcons.bookmarkCheck), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('la respuesta de la pestaña anterior no pisa la nueva', (
    tester,
  ) async {
    final api = _ApiLenta()
      ..categoriasDadas = categoriasPrueba
      ..colaDada = [resumenPrueba(id: 5)]
      ..coleccionLenta = true;
    final montaje = Montaje(api: api);
    await tester.pumpWidget(
      montaje.pestana(const BibliotecaScreen(activa: true)),
    );
    await asentar(tester);

    await tester.tap(_pestanaLeidas);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(_pestanaGuardadas);
    await tester.pump(const Duration(milliseconds: 100));
    expect(api.colecciones, hasLength(2));

    api.colecciones[1].complete([
      resumenPrueba(id: 2, titulo: 'Guardada buena'),
    ]);
    await asentar(tester);
    api.colecciones[0].complete([resumenPrueba(id: 1, titulo: 'Leída vieja')]);
    await asentar(tester);

    expect(find.text('Guardada buena'), findsOneWidget);
    expect(find.text('Leída vieja'), findsNothing);
  });

  testWidgets('con activa false no pide; al volver a true, sí', (tester) async {
    m.api.colaDada = [];
    await montar(tester);
    await tester.pumpWidget(m.pestana(const BibliotecaScreen(activa: false)));
    await asentar(tester);
    final antes = _pedidas(m.api, 'coleccion');

    m.servicios.avisarCambio();
    await asentar(tester);
    expect(_pedidas(m.api, 'coleccion'), antes);

    await tester.pumpWidget(m.pestana(const BibliotecaScreen(activa: true)));
    await asentar(tester);
    expect(_pedidas(m.api, 'coleccion'), antes + 1);
  });

  testWidgets('cada vacío dice lo suyo', (tester) async {
    await montar(tester);

    await tester.tap(_pestanaLeidas);
    await asentar(tester);
    expect(find.text('La estantería está por estrenar'), findsOneWidget);
    expect(
      find.text('Lo que leas se queda aquí, abierto para siempre.'),
      findsOneWidget,
    );

    await tester.tap(_pestanaGuardadas);
    await asentar(tester);
    expect(find.text('Nada guardado todavía'), findsOneWidget);
    expect(
      find.text('Dale al marcador en una píldora y la tendrás a mano.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('rama_filtro_2')));
    await asentar(tester);
    expect(find.text('Nada guardado todavía'), findsOneWidget);
    expect(
      find.text('De esta rama, nada. Prueba con «Todas».'),
      findsOneWidget,
    );

    await tester.tap(_pestanaParaLeer);
    await asentar(tester);
    expect(find.text('Nada por leer'), findsOneWidget);
  });

  testWidgets('si fallan las ramas, sale «Todas» y la lista funciona', (
    tester,
  ) async {
    m.api.errores['categorias'] = sinRed;
    await montar(tester);

    expect(find.byKey(const ValueKey('rama_todas')), findsOneWidget);
    expect(find.byKey(const ValueKey('rama_filtro_2')), findsNothing);
    expect(find.text('Una de la cola'), findsOneWidget);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('las tres pestañas a 320 en $identidad con letra ×$letra', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: letra);
        const largo =
            'Un título bastante largo para ver cómo se parte en varias líneas';
        m.api.colaDada = [resumenPrueba(id: 5, titulo: largo)];
        m.api.coleccionDada = [
          resumenPrueba(id: 3, titulo: largo, guardada: true),
        ];
        await montar(tester);
        expect(tester.takeException(), isNull);

        for (final pestana in [_pestanaLeidas, _pestanaGuardadas]) {
          await tester.tap(pestana);
          await asentar(tester);
          expect(tester.takeException(), isNull);
          final x = find.byKey(const ValueKey('guardar_3'));
          expect(x, findsOneWidget);
          expect(
            tester.getRect(x).right,
            lessThanOrEqualTo(tester.view.physicalSize.width),
          );
        }
      });
    }
  }
}
