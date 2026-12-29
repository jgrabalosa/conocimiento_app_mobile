import 'dart:async';

import 'package:conocimiento_app_mobile/models/match.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/temas.dart';
import 'package:conocimiento_app_mobile/screens/entrada_screen.dart';
import 'package:conocimiento_app_mobile/services/analytics_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

/// Falla o espera solo al pedir ciertos subtemas.
class _ApiPorSubtema extends ApiFalsa {
  final Set<int> rotos = {};
  final Map<int, Completer<void>> lentos = {};

  @override
  Future<LoteMatch> match({int? subtemaId, Set<int> excluir = const {}}) async {
    await lentos[subtemaId]?.future;
    if (rotos.contains(subtemaId)) throw sinRed;
    return super.match(subtemaId: subtemaId, excluir: excluir);
  }
}

/// La primera pantalla de quien llega nuevo: «¿Cuál te cuento primero?».
void main() {
  late Montaje m;
  late _ApiPorSubtema api;
  late List<int> elegidas;
  late int sinNada;
  final eventos = <String>[];

  setUp(() {
    api = _ApiPorSubtema();
    m = Montaje(api: api);
    elegidas = [];
    sinNada = 0;
    eventos.clear();
    AnalyticsConocimiento.enviarEvento = (n, p) async => eventos.add('$n $p');
  });
  tearDown(AnalyticsConocimiento.restaurar);

  Tema tema(int id, {List<int>? subtemas, String? nombre}) => Tema(
    id: id,
    codigo: 'mente',
    nombre: nombre ?? 'Tema $id',
    color: '#8C7BD6',
    subtemas: [
      for (final s in subtemas ?? [id])
        Subtema(
          cuenta: CuentaSubtema(id: s, titulo: 'S$s', total: 3),
        ),
    ],
  );

  /// La píldora [id], del subtema [subtema].
  TarjetaMatch carta(int id, int subtema, {String? gancho}) => TarjetaMatch(
    pildora: PildoraResumen(
      id: id,
      titulo: 'Píldora $id',
      gancho: gancho ?? '¿Gancho $id?',
      minutos: 2,
    ),
    subtema: CuentaSubtema(id: subtema),
  );

  Future<void> abrir(WidgetTester tester, List<Tema> temas) async {
    await tester.pumpWidget(
      m.app(
        EntradaScreen(
          temas: TemasUsuario(nuevo: true, temas: temas),
          alElegir: (t) => elegidas.add(t.id),
          alNoHaber: () => sinNada++,
        ),
      ),
    );
    await asentar(tester);
  }

  final eligeNori = find.byKey(const ValueKey('entrada_elige_nori'));
  Finder gancho(int id) => find.byKey(ValueKey('entrada_gancho_$id'));

  /// Los que se ven, de arriba abajo.
  List<String> ganchos(WidgetTester tester) => [
    for (final t in tester.widgetList<Text>(find.textContaining('¿Gancho')))
      t.data!,
  ];

  void cuatro() => api.tarjetasDadas = [
    for (var i = 1; i <= 4; i++) ...[carta(i * 10, i), carta(i * 10 + 1, i)],
  ];

  testWidgets('Nori pregunta y enseña un gancho de cada tema, de los que da el '
      'servidor', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    cuatro();
    await abrir(tester, [for (var i = 1; i <= 4; i++) tema(i)]);
    expect(
      find.text('Hola, soy Nori. Te cuento ideas de libros en dos minutos.'),
      findsOneWidget,
    );
    expect(find.text('¿Cuál te cuento primero?'), findsOneWidget);
    expect(ganchos(tester), [
      '¿Gancho 10?',
      '¿Gancho 20?',
      '¿Gancho 30?',
      '¿Gancho 40?',
    ]);
    for (var i = 1; i <= 4; i++) {
      expect(find.text('Tema $i'), findsOneWidget);
    }
    expect(find.byType(Checkbox), findsNothing);
    // Los cuatro y el botón, sin deslizar.
    expect(
      tester.getRect(gancho(40)).bottom,
      lessThan(tester.getRect(eligeNori).top),
    );
  });

  testWidgets('se elige una, y una sola vez', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    cuatro();
    await abrir(tester, [for (var i = 1; i <= 4; i++) tema(i)]);
    final vibraciones = escucharVibracion(tester);
    await tester.tap(gancho(20));
    await tester.tap(gancho(30));
    await tester.tap(eligeNori);
    await tester.pump();
    expect(elegidas, [20]);
    expect(eventos, ['entrada_pildora {pildora: 20, elige: usuario}']);
    expect(vibraciones, hasLength(1));
  });

  testWidgets('«Elige tú, Nori» abre una de las que se ven; mientras llegan, '
      'no se puede', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    cuatro();
    final espera = api.esperas['match'] = Completer<void>();
    await abrir(tester, [for (var i = 1; i <= 4; i++) tema(i)]);
    expect(find.text('¿Cuál te cuento primero?'), findsOneWidget);
    expect(ganchos(tester), isEmpty);
    expect(find.byType(SkeletonPulso), findsOneWidget);
    expect(tester.widget<OutlinedButton>(eligeNori).onPressed, isNull);

    espera.complete();
    await asentar(tester);
    expect(find.byType(SkeletonPulso), findsNothing);
    await tester.tap(find.text('Elige tú, Nori'));
    // El azar de los tests da la vuelta a la lista.
    expect(elegidas, [40]);
    expect(eventos, ['entrada_pildora {pildora: 40, elige: nori}']);
  });

  testWidgets('con el nombre que le puso en otra app de Norday', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    nombreMascotaNotifier.value = ' Lola ';
    addTearDown(() => nombreMascotaNotifier.value = null);
    cuatro();
    await abrir(tester, [for (var i = 1; i <= 4; i++) tema(i)]);
    expect(find.textContaining('Hola, soy Lola.'), findsOneWidget);
    expect(find.text('Elige tú, Lola'), findsOneWidget);
  });

  testWidgets('con menos temas que sitios, más de los que hay, por turnos', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    api.tarjetasDadas = [
      for (final i in [10, 11, 12]) carta(i, 1),
      carta(20, 2),
    ];
    await abrir(tester, [tema(1), tema(2)]);
    expect(ganchos(tester), [
      '¿Gancho 10?',
      '¿Gancho 20?',
      '¿Gancho 11?',
      '¿Gancho 12?',
    ]);
  });

  testWidgets('con una sola no hay entre qué elegir', (tester) async {
    api.tarjetasDadas = [carta(10, 1)];
    await abrir(tester, [tema(1)]);
    expect(find.text('¿Te cuento esta?'), findsOneWidget);
    expect(eligeNori, findsNothing);
    await tester.tap(gancho(10));
    expect(elegidas, [10]);
  });

  testWidgets('con más temas que sitios, cuatro y en su orden', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    api.tarjetasDadas = [for (var i = 1; i <= 6; i++) carta(i * 10, i)];
    await abrir(tester, [for (var i = 1; i <= 6; i++) tema(i)]);
    expect(ganchos(tester), [
      '¿Gancho 30?',
      '¿Gancho 40?',
      '¿Gancho 50?',
      '¿Gancho 60?',
    ]);
    expect(api.llamadas, hasLength(4));
  });

  testWidgets('si de un subtema no hay, de otro del mismo tema; y una sin '
      'gancho no se enseña', (tester) async {
    // El azar de los tests empieza por el último.
    api.tarjetasDadas = [carta(10, 1), carta(20, 2, gancho: '')];
    await abrir(tester, [
      tema(1, subtemas: [1, 2, 3]),
    ]);
    expect(api.llamadas, ['match 3 ', 'match 2 ', 'match 1 ']);
    expect(ganchos(tester), ['¿Gancho 10?']);
  });

  testWidgets('sin ninguna no se queda nadie aquí', (tester) async {
    await abrir(tester, [tema(1), tema(2)]);
    expect(sinNada, 1);
  });

  testWidgets('sin red lo dice, y «Reintentar» lo arregla', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    cuatro();
    api.errores['match'] = sinRed;
    await abrir(tester, [for (var i = 1; i <= 4; i++) tema(i)]);
    expect(find.text('¿Cuál te cuento primero?'), findsNothing);
    expect(sinNada, 0);

    api.errores.clear();
    final espera = api.esperas['match'] = Completer<void>();
    await tester.tap(find.text((await textos()).errorReintentar));
    await asentar(tester);
    // Mientras tanto, los huecos: ni el error ni una pantalla vacía.
    expect(find.byType(SkeletonPulso), findsOneWidget);
    espera.complete();
    await asentar(tester);
    expect(ganchos(tester), hasLength(4));
  });

  testWidgets('si falla un tema, los demás salen, y su sitio lo ocupa otra', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    cuatro();
    api.rotos.add(2);
    await abrir(tester, [for (var i = 1; i <= 4; i++) tema(i)]);
    expect(ganchos(tester), [
      '¿Gancho 10?',
      '¿Gancho 30?',
      '¿Gancho 40?',
      '¿Gancho 11?',
    ]);
  });

  testWidgets('uno que tarda no deja esperando a los que ya están; si tardan '
      'todos, se sigue esperando', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    cuatro();
    for (var i = 1; i <= 4; i++) {
      api.lentos[i] = Completer<void>();
    }
    await abrir(tester, [for (var i = 1; i <= 4; i++) tema(i)]);
    await tester.pump(EntradaScreen.paciencia);
    await asentar(tester);
    expect(find.byType(SkeletonPulso), findsOneWidget);
    expect(sinNada, 0);
    for (final c in api.lentos.values) {
      c.complete();
    }
    await asentar(tester);
    expect(ganchos(tester), hasLength(4));

    await tester.pumpWidget(const SizedBox());
    api.lentos
      ..clear()
      ..[3] = Completer<void>();
    await abrir(tester, [for (var i = 1; i <= 4; i++) tema(i)]);
    expect(ganchos(tester), isEmpty);
    await tester.pump(EntradaScreen.paciencia);
    await asentar(tester);
    expect(ganchos(tester), hasLength(4));
    expect(ganchos(tester), isNot(contains('¿Gancho 30?')));
    api.lentos[3]!.complete();
    await asentar(tester);
    expect(ganchos(tester), isNot(contains('¿Gancho 30?')));
  });

  testWidgets('TalkBack lee cada una como un botón, con su tema', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    final lector = tester.ensureSemantics();
    cuatro();
    await abrir(tester, [for (var i = 1; i <= 4; i++) tema(i)]);
    expect(
      tester.getSemantics(gancho(10)),
      isSemantics(
        label: 'Tema 1. ¿Gancho 10?',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('¿Cuál te cuento primero?')),
      isSemantics(isHeader: true),
    );
    tester.semantics.tap(find.semantics.byLabel('Tema 3. ¿Gancho 30?'));
    expect(elegidas, [30]);
    lector.dispose();
  });

  final largo = 'Un gancho larguísimo que ocupa lo que haga falta ' * 3;
  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('a 320 en $identidad, letra ×$letra: enteros, sin desbordes y '
          'con el botón a la vista', (tester) async {
        pantalla(tester, identidad: identidad, letra: letra);
        cuatro();
        api.tarjetasDadas = [carta(5, 4, gancho: largo), ...api.tarjetasDadas];
        // También mientras llegan.
        final espera = api.esperas['match'] = Completer<void>();
        await abrir(tester, [for (var i = 1; i <= 4; i++) tema(i)]);
        expect(tester.takeException(), isNull);
        espera.complete();
        await asentar(tester);
        expect(tester.takeException(), isNull);
        expect(tester.getRect(eligeNori).bottom, lessThanOrEqualTo(640));
        await tester.ensureVisible(gancho(5));
        await tester.pump(const Duration(milliseconds: 100));
        final texto = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(largo),
            matching: find.byType(RichText),
          ),
        );
        expect(texto.didExceedMaxLines, isFalse);
        expect(
          tester.getRect(gancho(5)).height,
          greaterThan(texto.size.height),
        );
        expect(tester.takeException(), isNull);
        // Es la última: con la letra grande, hay que deslizar para ver su final.
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -9000),
        );
        await tester.pump();
        await tester.tapAt(
          tester.getBottomRight(gancho(5)) - const Offset(40, 40),
        );
        expect(elegidas, [5]);
      });
    }
  }
}
