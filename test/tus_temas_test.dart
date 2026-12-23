import 'package:conocimiento_app_mobile/screens/entrada_screen.dart';
import 'package:conocimiento_app_mobile/services/analytics_conocimiento.dart';
import 'package:conocimiento_app_mobile/widgets/hoja_temas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

Finder _tema(int id) => find.byKey(ValueKey('tema_$id'));
Finder _subtema(int id) => find.byKey(ValueKey('subtema_$id'));
final _seguir = find.byKey(const ValueKey('temas_seguir'));

bool? _marcada(WidgetTester tester, Finder fila) => tester
    .widget<Checkbox>(
      find.descendant(of: fila, matching: find.byType(Checkbox)),
    )
    .value;

bool _sePuede(WidgetTester tester) =>
    tester.widget<ElevatedButton>(_seguir).onPressed != null;

void main() {
  late Montaje m;
  final eventos = <String>[];
  setUp(() {
    m = Montaje();
    m.api.temasDados = temasPrueba();
    eventos.clear();
    AnalyticsConocimiento.enviarEvento = (n, p) async => eventos.add('$n $p');
  });
  tearDown(AnalyticsConocimiento.restaurar);

  Future<void> tocar(WidgetTester tester, Finder que) async {
    await tester.ensureVisible(que);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(que);
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('la hoja', () {
    bool? devuelto;
    Future<void> abrir(WidgetTester tester) async {
      devuelto = null;
      await tester.pumpWidget(
        m.app(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async =>
                    devuelto = await mostrarHojaTemas(context),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await asentar(tester);
    }

    testWidgets('tocar un tema apaga los suyos, y otra vez los enciende', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(400, 900));
      await abrir(tester);
      expect(_marcada(tester, _tema(1)), isTrue);

      await tocar(tester, _tema(1));
      expect(_marcada(tester, _tema(1)), isFalse);
      expect(_marcada(tester, _subtema(1)), isFalse);
      expect(_marcada(tester, _subtema(2)), isFalse);
      expect(_marcada(tester, _subtema(3)), isTrue);

      await tocar(tester, _subtema(1));
      expect(_marcada(tester, _tema(1)), isNull, reason: 'a medias');
      await tocar(tester, _tema(1));
      expect(_marcada(tester, _subtema(2)), isTrue);
    });

    testWidgets('«Listo» guarda lo apagado, avisa y se cierra', (tester) async {
      pantalla(tester, tamano: const Size(400, 900));
      await abrir(tester);
      await tocar(tester, _subtema(2));
      await tocar(tester, _subtema(5));
      await tocar(tester, _seguir);
      await asentar(tester);
      expect(m.api.temasGuardados, [
        {2, 5},
      ]);
      expect(m.servicios.cambios.value, 1);
      expect(eventos, ['temas_cambiados {encendidos: 4}']);
      expect(find.byType(HojaTemas), findsNothing);
      expect(devuelto, isTrue);
    });

    testWidgets('sin cambios no guarda; cerrarla tampoco', (tester) async {
      pantalla(tester, tamano: const Size(400, 900));
      await abrir(tester);
      await tocar(tester, _seguir);
      await asentar(tester);
      expect(devuelto, isFalse);

      await abrir(tester);
      await tocar(tester, _subtema(2));
      nordayNavigatorKey.currentState!.pop();
      await asentar(tester);
      expect(m.api.temasGuardados, isEmpty);
      expect(devuelto, isFalse);
    });

    testWidgets('sin ninguno encendido no se puede seguir, y lo dice', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(400, 900));
      final t = await textos();
      await abrir(tester);
      for (final id in [1, 2, 3]) {
        await tocar(tester, _tema(id));
      }
      expect(find.text(t.temasFaltaUno), findsOneWidget);
      expect(_sePuede(tester), isFalse);
      await tocar(tester, _subtema(6));
      expect(find.text(t.temasFaltaUno), findsNothing);
      expect(_sePuede(tester), isTrue);
    });

    testWidgets('si guardar falla se queda, lo dice dentro y se repite', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(400, 900));
      final t = await textos();
      await abrir(tester);
      m.api.errores['guardarTemas'] = sinRed;
      await tocar(tester, _subtema(2));
      await tocar(tester, _seguir);
      await asentar(tester);
      expect(find.text(t.temasErrorGuardar), findsOneWidget);
      expect(_marcada(tester, _subtema(2)), isFalse);
      m.api.errores.clear();
      await tocar(tester, _seguir);
      await asentar(tester);
      expect(m.api.temasGuardados, hasLength(1));
      expect(find.byType(HojaTemas), findsNothing);
    });

    testWidgets('sin red al abrir, el error con su botón', (tester) async {
      pantalla(tester, tamano: const Size(400, 900));
      m.api.errores['temas'] = sinRed;
      await abrir(tester);
      m.api.errores.clear();
      await tester.tap(find.text((await textos()).errorReintentar));
      await asentar(tester);
      expect(_tema(1), findsOneWidget);
    });

    testWidgets('TalkBack lee cada fila como una casilla', (tester) async {
      pantalla(tester, tamano: const Size(400, 900));
      final lector = tester.ensureSemantics();
      await abrir(tester);
      expect(
        tester.getSemantics(_subtema(1)),
        isSemantics(
          label: 'Farolas\n12 píldoras',
          hasCheckedState: true,
          isChecked: true,
          hasTapAction: true,
        ),
      );
      lector.dispose();
    });
  });

  group('la entrada', () {
    var empezado = 0;
    Future<void> abrir(WidgetTester tester) async {
      empezado = 0;
      await tester.pumpWidget(
        m.app(
          EntradaScreen(temas: m.api.temasDados, alEmpezar: () => empezado++),
        ),
      );
      await asentar(tester);
    }

    testWidgets('todos encendidos, y «Empezar» los guarda', (tester) async {
      pantalla(tester, tamano: const Size(400, 1400));
      await abrir(tester);
      expect(find.text((await textos()).entradaTitulo), findsOneWidget);
      await tester.tap(_seguir);
      await asentar(tester);
      expect(m.api.temasGuardados, [<int>{}]);
      expect(empezado, 1);
      expect(eventos, ['entrada_temas {encendidos: 6}']);
    });

    testWidgets('sin red no pasa: lo dice y se puede repetir', (tester) async {
      pantalla(tester, tamano: const Size(400, 1400));
      await abrir(tester);
      m.api.errores['guardarTemas'] = sinRed;
      await tester.tap(_seguir);
      await asentar(tester);
      expect(empezado, 0);
      expect(find.text((await textos()).temasErrorGuardar), findsOneWidget);
      m.api.errores.clear();
      await tester.tap(_seguir);
      await asentar(tester);
      expect(empezado, 1);
    });

    for (final identidad in identidadesPrueba) {
      for (final letra in [1.0, 2.0]) {
        testWidgets('a 320 en $identidad, letra ×$letra, sin desbordes y con '
            'el botón a la vista', (tester) async {
          pantalla(tester, identidad: identidad, letra: letra);
          await abrir(tester);
          expect(tester.takeException(), isNull);
          expect(tester.getRect(_seguir).bottom, lessThanOrEqualTo(640));
          await tester.ensureVisible(_subtema(6));
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
          expect(tester.getSize(_subtema(6)).height, greaterThanOrEqualTo(48));
        });
      }
    }
  });
}
