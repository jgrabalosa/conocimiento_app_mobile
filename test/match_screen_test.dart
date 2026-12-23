import 'dart:async';

import 'package:conocimiento_app_mobile/models/match.dart';
import 'package:conocimiento_app_mobile/models/pestana.dart';
import 'package:conocimiento_app_mobile/models/temas.dart';
import 'package:conocimiento_app_mobile/screens/match_screen.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/widgets/hoja_temas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

Finder _carta(int id) => find.textContaining('Gancho $id:');
Finder _clave(String c) => find.byKey(ValueKey(c));

/// Contesta a `match()` cuando se le diga.
class _ApiLenta extends ApiFalsa {
  Completer<void>? espera;

  @override
  Future<LoteMatch> match({int? subtemaId, Set<int> excluir = const {}}) async {
    await espera?.future;
    return super.match(subtemaId: subtemaId, excluir: excluir);
  }
}

void main() {
  late Montaje m;

  setUp(() {
    m = Montaje(api: _ApiLenta());
    m.api.tarjetasDadas = [for (var i = 1; i <= 12; i++) tarjetaPrueba(i)];
    m.api.temasDados = temasPrueba();
  });

  Future<void> montar(WidgetTester tester, {bool activa = true}) async {
    await tester.pumpWidget(m.pestana(MatchScreen(activa: activa)));
    await asentar(tester);
  }

  Future<void> tocar(WidgetTester tester, String clave) async {
    await tester.tap(_clave(clave));
    await asentar(tester);
  }

  List<String> pedidas() =>
      m.api.llamadas.where((l) => l.startsWith('match ')).toList();

  testWidgets('enseña la primera y pide más antes de acabarse', (tester) async {
    await montar(tester);
    expect(_carta(1), findsOneWidget);
    expect(_carta(2), findsNothing);
    expect(pedidas(), ['match - ']);

    await tocar(tester, 'match_no');
    await tocar(tester, 'match_no');
    expect(pedidas(), hasLength(1));
    await tocar(tester, 'match_no');
    // Quedan la 4 y la 5: pide otras, sin esas ni la que se acaba de decidir.
    expect(pedidas(), ['match - ', 'match - 4,5,3']);
    expect(_carta(4), findsOneWidget);
  });

  testWidgets('entre una y otra no hay espera aunque el servidor tarde', (
    tester,
  ) async {
    await montar(tester);
    (m.api as _ApiLenta).espera = Completer();
    for (var i = 1; i <= 4; i++) {
      expect(_carta(i), findsOneWidget);
      await tocar(tester, 'match_no');
    }
    expect(_carta(5), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    (m.api as _ApiLenta).espera!.complete();
    await asentar(tester);
    await tocar(tester, 'match_no');
    expect(_carta(6), findsOneWidget);
  });

  testWidgets('«Leer» la deja por leer y la abre', (tester) async {
    m.api.pildorasDadas = {1: pildoraPrueba(id: 1)};
    await montar(tester);
    final antes = m.servicios.cambios.value;
    await tocar(tester, 'match_leer');
    expect(m.api.llamadas, containsAllInOrder(['ponerEnCola 1', 'pildora 1']));
    expect(find.byType(PildoraScreen), findsOneWidget);
    expect(m.servicios.cambios.value, antes + 1);

    Navigator.of(tester.element(find.byType(PildoraScreen))).pop();
    await asentar(tester);
    expect(_carta(2), findsOneWidget);
  });

  testWidgets('deslizar a la derecha también la abre', (tester) async {
    m.api.pildorasDadas = {1: pildoraPrueba(id: 1)};
    await montar(tester);
    await tester.drag(_carta(1), const Offset(200, 0));
    await asentar(tester);
    expect(find.byType(PildoraScreen), findsOneWidget);
  });

  testWidgets('«Luego» la deja por leer y sale la siguiente', (tester) async {
    await montar(tester);
    final antes = m.servicios.cambios.value;
    await tocar(tester, 'match_luego');
    expect(m.api.llamadas, contains('ponerEnCola 1'));
    expect(m.api.llamadas.where((l) => l.startsWith('pildora')), isEmpty);
    expect(m.servicios.cambios.value, antes + 1);
    expect(_carta(2), findsOneWidget);
    expect(_clave('match_deshacer'), findsNothing);
  });

  testWidgets('«Luego» sin guardar: vuelve la carta, se dice y se repite', (
    tester,
  ) async {
    final t = await textos();
    m.api.errores['ponerEnCola'] = sinRed;
    await montar(tester);
    await tocar(tester, 'match_luego');
    expect(_carta(1), findsOneWidget);
    expect(find.text(t.matchErrorCola), findsOneWidget);

    m.api.errores.clear();
    await tocar(tester, 'match_luego');
    expect(find.text(t.matchErrorCola), findsNothing);
    expect(_carta(2), findsOneWidget);
    expect(m.api.llamadas.where((l) => l == 'ponerEnCola 1'), hasLength(2));
  });

  testWidgets('«No» se puede deshacer hasta la siguiente decisión', (
    tester,
  ) async {
    await montar(tester);
    expect(_clave('match_deshacer'), findsNothing);
    await tocar(tester, 'match_no');
    expect(m.api.llamadas, contains('descartar 1'));
    expect(_carta(2), findsOneWidget);

    await tocar(tester, 'match_deshacer');
    expect(m.api.llamadas, contains('deshacerDescarte 1'));
    expect(_carta(1), findsOneWidget);
    expect(_clave('match_deshacer'), findsNothing);

    await tocar(tester, 'match_no');
    await tocar(tester, 'match_luego');
    expect(_clave('match_deshacer'), findsNothing);
  });

  testWidgets('un «Deshacer» no adelanta a su «No»', (tester) async {
    await montar(tester);
    await tester.tap(_clave('match_no'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tocar(tester, 'match_deshacer');
    expect(
      m.api.llamadas,
      containsAllInOrder(['descartar 1', 'deshacerDescarte 1']),
    );
  });

  testWidgets('si falla el «No», se sigue sin decir nada', (tester) async {
    m.api.errores['descartar'] = sinRed;
    await montar(tester);
    await tocar(tester, 'match_no');
    final t = await textos();
    expect(find.text(t.matchErrorCola), findsNothing);
    expect(_carta(2), findsOneWidget);
  });

  testWidgets('la última sin confirmar: espera al envío y dice el final', (
    tester,
  ) async {
    m.api.tarjetasDadas = [tarjetaPrueba(1)];
    m.api.finDado = FinMatch.porLeer;
    await montar(tester);
    await tocar(tester, 'match_luego');
    final t = await textos();
    expect(find.text(t.matchPorLeerTitulo), findsOneWidget);
  });

  group('cada final, con su salida', () {
    Future<void> acabar(
      WidgetTester tester,
      FinMatch fin, {
      bool hayMas = false,
    }) async {
      m.api
        ..tarjetasDadas = []
        ..finDado = fin
        ..hayMasDado = hayMas;
      await montar(tester);
    }

    final accion = _clave('estado_vacio_accion');

    testWidgets('quedan cerradas: a la Biblioteca', (tester) async {
      await acabar(tester, FinMatch.cerradas);
      final t = await textos();
      expect(find.text(t.matchCerradasTitulo), findsOneWidget);
      await tester.tap(accion);
      expect(m.servicios.pestanaPedida.value, PestanaConocimiento.biblioteca);
    });

    testWidgets('todas por leer: a la Biblioteca', (tester) async {
      await acabar(tester, FinMatch.porLeer, hayMas: true);
      final t = await textos();
      expect(find.text(t.matchPorLeerTextoMas), findsOneWidget);
      await tester.tap(accion);
      expect(m.servicios.pestanaPedida.value, PestanaConocimiento.biblioteca);
    });

    testWidgets('leídas las de sus temas: «Tus temas»', (tester) async {
      await acabar(tester, FinMatch.todoLeido, hayMas: true);
      await tester.tap(accion);
      await asentar(tester);
      expect(find.byType(HojaTemas), findsOneWidget);
    });

    testWidgets('leídas todas: escribirnos', (tester) async {
      await acabar(tester, FinMatch.todoLeido);
      final t = await textos();
      expect(find.text(t.matchTodoTitulo), findsOneWidget);
      expect(find.text(t.matchTodoAccion), findsOneWidget);
    });

    testWidgets('sin píldoras: probar otra vez', (tester) async {
      await acabar(tester, FinMatch.sinPildoras);
      m.api.tarjetasDadas = [tarjetaPrueba(1)];
      await tester.tap(accion);
      await asentar(tester);
      expect(_carta(1), findsOneWidget);
    });

    testWidgets('un cambio de fuera vuelve a mirar', (tester) async {
      await acabar(tester, FinMatch.cerradas);
      m.api.tarjetasDadas = [tarjetaPrueba(8)];
      m.servicios.avisarCambio();
      await asentar(tester);
      expect(_carta(8), findsOneWidget);
    });
  });

  testWidgets('un solo subtema: se dice, se pide y se quita', (tester) async {
    m.api.tarjetasDadas = [
      tarjetaPrueba(1),
      tarjetaPrueba(
        2,
        subtema: const CuentaSubtema(id: 9, titulo: 'Mesas', total: 12),
      ),
    ];
    m.api.finDado = FinMatch.subtema;
    m.servicios.verSolo(const CuentaSubtema(id: 9, titulo: 'Mesas'));
    await montar(tester);
    final t = await textos();
    expect(pedidas(), ['match 9 ']);
    expect(find.text('Solo Mesas'), findsOneWidget);
    expect(_carta(2), findsOneWidget);

    await tocar(tester, 'match_no');
    expect(find.text(t.matchSubtemaTitulo('Mesas')), findsOneWidget);
    await tester.tap(_clave('estado_vacio_accion'));
    await asentar(tester);
    expect(find.text('Solo Mesas'), findsNothing);
    expect(_carta(1), findsOneWidget);
  });

  testWidgets('al cambiar «Tus temas» se empieza de cero', (tester) async {
    await montar(tester);
    await tocar(tester, 'match_temas');
    m.api.tarjetasDadas = [tarjetaPrueba(30)];
    await tester.tap(find.text('Farolas'));
    await tester.pump();
    await tocar(tester, 'temas_seguir');
    await asentar(tester);
    expect(_carta(30), findsOneWidget);
    expect(_carta(1), findsNothing);
  });

  testWidgets('sin red: reintentar, o la Biblioteca', (tester) async {
    m.api.errores['match'] = sinRed;
    await montar(tester);
    await tester.tap(_clave('match_error_biblioteca'));
    expect(m.servicios.pestanaPedida.value, PestanaConocimiento.biblioteca);

    m.api.errores.clear();
    await tester.tap(find.text('Reintentar'));
    await asentar(tester);
    expect(_carta(1), findsOneWidget);
  });

  testWidgets('tras un fallo, volver a la pestaña prueba otra vez', (
    tester,
  ) async {
    m.api.errores['match'] = errorApi(MotivoError.otro);
    await montar(tester);
    await montar(tester, activa: false);
    m.api.errores.clear();
    await montar(tester);
    expect(_carta(1), findsOneWidget);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('a 320 en $identidad, letra ×$letra, sin desbordes', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: letra);
        m.api.tarjetasDadas = [
          for (var i = 1; i <= 3; i++) tarjetaPrueba(i, portadaSvg: svgPrueba),
        ];
        m.servicios.verSolo(
          const CuentaSubtema(id: 4, titulo: 'Decisiones pequeñas'),
        );
        await montar(tester);
        await tocar(tester, 'match_no');
        expect(tester.takeException(), isNull);
        final marco = Offset.zero & tester.view.physicalSize;
        for (final c in [
          'match_leer',
          'match_luego',
          'match_no',
          'match_deshacer',
          'match_temas',
        ]) {
          final r = tester.getRect(_clave(c));
          expect(marco.expandToInclude(r), marco, reason: c);
          expect(r.height, greaterThanOrEqualTo(48), reason: c);
        }
        // Y los finales, con su botón a la vista o deslizando.
        m.api.tarjetasDadas = [];
        m.servicios.avisarTemas();
        await asentar(tester);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(_clave('estado_vacio_accion'));
      });
    }
  }
}
