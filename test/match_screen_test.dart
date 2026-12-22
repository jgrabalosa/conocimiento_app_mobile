import 'package:conocimiento_app_mobile/screens/match_screen.dart';
import 'package:conocimiento_app_mobile/screens/para_leer_screen.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

const _primera = 'Gancho de la primera';
const _segunda = 'Gancho de la segunda';

void main() {
  late Montaje m;

  setUp(() {
    m = Montaje();
    m.api.matchDados = [
      resumenPrueba(id: 3, gancho: _primera),
      resumenPrueba(id: 4, titulo: 'Otra distinta', gancho: _segunda),
    ];
  });

  Future<void> montar(WidgetTester tester) async {
    await tester.pumpWidget(m.pestana(const MatchScreen()));
    await asentar(tester);
  }

  int pedidas() => m.api.llamadas.where((l) => l == 'siguienteMatch').length;
  int cuentas() => m.api.llamadas.where((l) => l == 'cola').length;

  testWidgets('enseña la primera, el aviso y el botón con la cuenta', (
    tester,
  ) async {
    m.api.colaDada = [resumenPrueba(id: 8), resumenPrueba(id: 9)];
    await montar(tester);

    expect(find.text(_primera), findsOneWidget);
    expect(find.text('También puedes deslizar la tarjeta.'), findsOneWidget);
    expect(find.text('Para leer · 2'), findsOneWidget);
  });

  testWidgets('el aviso de deslizar se esconde con poco alto o letra grande', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 540));
    await montar(tester);
    expect(find.text('También puedes deslizar la tarjeta.'), findsNothing);

    pantalla(tester, letra: 2, tamano: const Size(400, 900));
    await montar(tester);
    expect(find.text('También puedes deslizar la tarjeta.'), findsNothing);
  });

  testWidgets('«Para leer · n»: en la barra si cabe, debajo si no', (
    tester,
  ) async {
    m.api.colaDada = [resumenPrueba(id: 8)];
    final boton = find.byKey(const ValueKey('match_para_leer'));

    pantalla(tester, tamano: const Size(480, 800));
    await montar(tester);
    expect(
      find.descendant(of: find.byType(AppBar), matching: boton),
      findsOneWidget,
    );

    pantalla(tester, tamano: const Size(320, 640));
    await montar(tester);
    expect(
      find.descendant(of: find.byType(AppBar), matching: boton),
      findsNothing,
    );
    expect(boton, findsOneWidget);
  });

  testWidgets('el botón de la cuenta abre «Para leer»', (tester) async {
    m.api.colaDada = [resumenPrueba(id: 8, titulo: 'Guardada de antes')];
    await montar(tester);

    await tester.tap(find.byKey(const ValueKey('match_para_leer')));
    await asentar(tester);

    expect(find.byType(ParaLeerScreen), findsOneWidget);
  });

  testWidgets('sin saber la cuenta, el botón dice «Para leer»', (tester) async {
    m.api.errores['cola'] = sinRed;
    await montar(tester);

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('match_para_leer')),
        matching: find.text('Para leer'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('el botón «Para leer» la guarda y sale la segunda', (
    tester,
  ) async {
    await montar(tester);
    final antes = m.servicios.cambios.value;

    await tester.tap(find.widgetWithText(ElevatedButton, 'Para leer'));
    await asentar(tester);

    expect(m.api.llamadas, contains('ponerEnCola 3'));
    expect(m.servicios.cambios.value, antes + 1);
    expect(find.text(_segunda), findsOneWidget);
    expect(find.text(_primera), findsNothing);
    expect(m.api.llamadas.where((l) => l.startsWith('pildora')), isEmpty);
  });

  testWidgets('arrastrar 200 a la derecha hace lo mismo', (tester) async {
    await montar(tester);
    final antes = m.servicios.cambios.value;

    await tester.drag(find.text(_primera), const Offset(200, 0));
    await asentar(tester);

    expect(m.api.llamadas, contains('ponerEnCola 3'));
    expect(m.servicios.cambios.value, antes + 1);
    expect(find.text(_segunda), findsOneWidget);
    expect(m.api.llamadas.where((l) => l.startsWith('pildora')), isEmpty);
  });

  testWidgets('a la izquierda descarta, sin avisar de cambios', (tester) async {
    await montar(tester);
    final antes = m.servicios.cambios.value;

    await tester.drag(find.text(_primera), const Offset(-200, 0));
    await asentar(tester);

    expect(m.api.llamadas, contains('descartar 3'));
    expect(m.api.llamadas.any((l) => l.startsWith('ponerEnCola')), isFalse);
    expect(m.servicios.cambios.value, antes);
    expect(find.text(_segunda), findsOneWidget);
    expect(m.api.llamadas.where((l) => l.startsWith('pildora')), isEmpty);
  });

  testWidgets('sin red al guardar: aviso, la misma tarjeta y vuelve a ir', (
    tester,
  ) async {
    m.api.errores['ponerEnCola'] = errorApi(MotivoError.otro, codigo: 500);
    await montar(tester);
    final antes = m.servicios.cambios.value;

    await tester.tap(find.widgetWithText(ElevatedButton, 'Para leer'));
    await asentar(tester);

    expect(find.text('No se ha guardado. Dale otra vez.'), findsOneWidget);
    expect(find.text(_primera), findsOneWidget);
    expect(m.servicios.cambios.value, antes);

    m.api.errores.remove('ponerEnCola');
    // Que el aviso se vaya: tapa el botón.
    await tester.pump(const Duration(seconds: 6));
    await asentar(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Para leer'));
    await asentar(tester);

    expect(m.api.llamadas.where((l) => l == 'ponerEnCola 3'), hasLength(2));
    expect(find.text(_segunda), findsOneWidget);
  });

  testWidgets('si falla descartar, se pasa a la siguiente sin aviso', (
    tester,
  ) async {
    m.api.errores['descartar'] = sinRed;
    await montar(tester);
    // El falso no la saca de la lista si falla: la sacamos como haría el
    // sorteo del servidor.
    m.api.matchDados.removeAt(0);

    await tester.tap(find.text('Paso'));
    await asentar(tester);

    expect(find.byType(SnackBar), findsNothing);
    expect(find.text(_segunda), findsOneWidget);
  });

  testWidgets('avisarCambio con tarjeta a la vista no pide otra', (
    tester,
  ) async {
    await montar(tester);
    final tarjetas = pedidas();
    final colas = cuentas();

    m.servicios.avisarCambio();
    await asentar(tester);

    expect(pedidas(), tarjetas);
    expect(cuentas(), colas + 1);
    expect(find.text(_primera), findsOneWidget);
  });

  testWidgets('es una pantalla con su título', (tester) async {
    await montar(tester);
    final t = await textos();

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text(t.matchTitulo),
      ),
      findsOneWidget,
    );
  });

  testWidgets('al acabarse, el vacío; con cola, su botón abre «Para leer»', (
    tester,
  ) async {
    m.api.matchDados = [resumenPrueba(id: 3, gancho: _primera)];
    m.api.colaDada = [resumenPrueba(id: 8, titulo: 'Guardada de antes')];
    await montar(tester);

    await tester.tap(find.text('Paso'));
    await asentar(tester);

    expect(find.text('Has llegado al fondo del montón'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(EstadoVacio),
        matching: find.text('Para leer'),
      ),
    );
    await asentar(tester);

    expect(find.byType(ParaLeerScreen), findsOneWidget);
    expect(find.text('Guardada de antes'), findsOneWidget);
  });

  testWidgets('vacío y sin cola: sin botón; avisarCambio vuelve a pedir', (
    tester,
  ) async {
    m.api.matchDados = [];
    await montar(tester);

    expect(find.text('Has llegado al fondo del montón'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EstadoVacio),
        matching: find.text('Para leer'),
      ),
      findsNothing,
    );

    m.api.matchDados = [resumenPrueba(id: 5, gancho: _segunda)];
    m.servicios.avisarCambio();
    await asentar(tester);

    expect(find.text(_segunda), findsOneWidget);
  });

  testWidgets('sin red de entrada, ErrorCarga; reintentar la trae', (
    tester,
  ) async {
    m.api.errores['siguienteMatch'] = sinRed;
    await montar(tester);

    expect(find.text('Reintentar'), findsOneWidget);

    m.api.errores.remove('siguienteMatch');
    await tester.tap(find.text('Reintentar'));
    await asentar(tester);

    expect(find.text(_primera), findsOneWidget);
  });

  testWidgets('si la siguiente no llega tras decidir, ErrorCarga', (
    tester,
  ) async {
    await montar(tester);

    await tester.tap(find.text('Paso'));
    // Falla justo la petición que sigue.
    m.api.errores['siguienteMatch'] = sinRed;
    await asentar(tester);

    expect(find.text('Reintentar'), findsOneWidget);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      for (final conDibujo in [false, true]) {
        testWidgets(
          'a 320 en $identidad, letra ×$letra, ${conDibujo ? 'con' : 'sin'} '
          'dibujo y gancho largo',
          (tester) async {
            pantalla(tester, identidad: identidad, letra: letra);
            m.api.matchDados = [resumenPrueba(id: 3, gancho: 'a' * 100)];
            if (conDibujo) m.api.portadasMatch = {3: svgPrueba};
            await tester.pumpWidget(m.pestana(const MatchScreen()));
            await asentar(tester);

            expect(tester.takeException(), isNull);
            final pantallaRect = Offset.zero & tester.view.physicalSize;
            final botones = find.byWidgetPredicate(
              (w) => w is ButtonStyleButton,
            );
            expect(botones, findsNWidgets(3));
            for (final b in botones.evaluate()) {
              final r = tester.getRect(find.byElementPredicate((e) => e == b));
              expect(
                pantallaRect.contains(r.topLeft) &&
                    pantallaRect.contains(r.bottomRight),
                isTrue,
                reason: 'un botón se sale de la pantalla: $r',
              );
            }
          },
        );
      }
    }
  }
}
