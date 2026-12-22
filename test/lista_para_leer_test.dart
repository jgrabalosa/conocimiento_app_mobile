import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/screens/para_leer_screen.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/widgets/lista_para_leer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

const _otraRama = RamaRef(
  id: 2,
  codigo: 'filosofia',
  nombre: 'Filosofía',
  color: '#D6A27B',
);

PildoraResumen _deOtraRama(int id, String titulo) =>
    PildoraResumen(id: id, titulo: titulo, gancho: 'g', rama: _otraRama);

void main() {
  late Montaje m;

  setUp(() {
    m = Montaje();
    m.api.colaDada = [
      resumenPrueba(id: 5, titulo: 'Primera de la cola'),
      resumenPrueba(id: 3, titulo: 'Segunda de la cola'),
    ];
    m.api.pildorasDadas = {3: pildoraPrueba()};
  });

  Future<void> montar(WidgetTester tester, {int? ramaId}) async {
    await tester.pumpWidget(m.pestana(ListaParaLeer(ramaId: ramaId)));
    await asentar(tester);
  }

  testWidgets('salen en el orden en que vienen', (tester) async {
    await montar(tester);

    final primera = tester.getTopLeft(find.text('Primera de la cola')).dy;
    final segunda = tester.getTopLeft(find.text('Segunda de la cola')).dy;
    expect(primera, lessThan(segunda));
    expect(find.byKey(const ValueKey('para_leer_5')), findsOneWidget);
  });

  testWidgets('tocar una abre la píldora', (tester) async {
    await montar(tester);

    await tester.tap(find.text('Segunda de la cola'));
    await asentar(tester);

    expect(find.byType(PildoraScreen), findsOneWidget);
  });

  testWidgets('quitar la manda y «Deshacer» la vuelve a poner', (tester) async {
    await montar(tester);

    await tester.tap(find.byKey(const ValueKey('quitar_3')));
    await asentar(tester);

    expect(m.api.llamadas, contains('quitarDeCola 3'));
    expect(find.text('Fuera de la lista'), findsOneWidget);
    expect(find.text('Segunda de la cola'), findsNothing);

    await tester.tap(find.text('Deshacer'));
    await asentar(tester);

    expect(m.api.llamadas, contains('ponerEnCola 3'));
  });

  testWidgets('dos toques seguidos, una sola llamada', (tester) async {
    m.api.quitarSaca = false;
    await montar(tester);

    final boton = find.byKey(const ValueKey('quitar_3'));
    await tester.tap(boton);
    await tester.tap(boton, warnIfMissed: false);
    await asentar(tester);

    expect(m.api.llamadas.where((l) => l == 'quitarDeCola 3'), hasLength(1));
  });

  testWidgets('con error al quitar, avisa y la fila sigue', (tester) async {
    m.api.errores['quitarDeCola'] = errorApi(MotivoError.otro, codigo: 500);
    await montar(tester);

    await tester.tap(find.byKey(const ValueKey('quitar_3')));
    await asentar(tester);

    expect(find.text('No se ha podido quitar. Dale otra vez.'), findsOneWidget);
    expect(find.text('Segunda de la cola'), findsOneWidget);
  });

  testWidgets('con ramaId, solo las de esa rama; sin ellas, el vacío de rama', (
    tester,
  ) async {
    m.api.colaDada = [
      resumenPrueba(id: 5, titulo: 'De mente'),
      _deOtraRama(8, 'De filosofía'),
    ];
    await montar(tester, ramaId: 2);

    expect(find.text('De filosofía'), findsOneWidget);
    expect(find.text('De mente'), findsNothing);
    // Filtra aquí: no pide otra vez.
    expect(m.api.llamadas.where((l) => l == 'cola'), hasLength(1));

    await montar(tester, ramaId: 99);
    expect(
      find.text('De esta rama no tienes nada guardado para luego.'),
      findsOneWidget,
    );
  });

  testWidgets('vacía del todo, dice que no hay nada', (tester) async {
    m.api.colaDada = [];
    await montar(tester);

    expect(find.text('Nada por leer'), findsOneWidget);
  });

  testWidgets('sin red de entrada, ErrorCarga', (tester) async {
    m.api.errores['cola'] = sinRed;
    await montar(tester);

    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('recarga cuando sube cambios', (tester) async {
    await montar(tester);
    m.api.colaDada = [resumenPrueba(id: 6, titulo: 'Recién llegada')];

    m.servicios.avisarCambio();
    await asentar(tester);

    expect(find.text('Recién llegada'), findsOneWidget);
    expect(find.text('Segunda de la cola'), findsNothing);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('la pantalla a 320 en $identidad con letra ×$letra', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: letra);
        m.api.colaDada = [
          resumenPrueba(
            id: 5,
            titulo: 'Un título bastante largo para ver cómo se parte en dos',
          ),
          resumenPrueba(id: 3),
        ];
        await tester.pumpWidget(m.app(const ParaLeerScreen()));
        await asentar(tester);

        expect(tester.takeException(), isNull);
        final ancho = tester.view.physicalSize.width;
        final x = find.byKey(const ValueKey('quitar_5'));
        expect(tester.getRect(x).right, lessThanOrEqualTo(ancho));
      });
    }
  }
}
