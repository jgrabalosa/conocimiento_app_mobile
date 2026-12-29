import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/ajustes_lectura.dart';
import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/widgets/barra_segmentos.dart';
import 'package:conocimiento_app_mobile/widgets/con_mas.dart';
import 'package:conocimiento_app_mobile/widgets/escena_por_pasos.dart';
import 'package:conocimiento_app_mobile/widgets/pagina_por_pasos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

Finder clave(String k) => find.byKey(ValueKey(k));

/// Abre la píldora por su tarjeta por pasos, ya parada en el primero.
Future<Montaje> abrir(
  WidgetTester tester, {
  PildoraCompleta? pildora,
  Papel papel = Papel.aJuego,
  bool contada = true,
}) async {
  final m = Montaje();
  m.api.pildorasDadas = {3: pildora ?? pildoraPorPasos()};
  m.servicios.lectura.value = AjustesLectura(papel: papel);
  await tester.pumpWidget(m.app(const PildoraScreen(pildoraId: 3)));
  await asentar(tester);
  await tester.tap(clave('pildora_siguiente'));
  await asentar(tester);
  if (contada) await contar(tester);
  return m;
}

/// El fotograma que se ve.
double fotograma(WidgetTester tester) {
  final lottie = tester.widget<Lottie>(clave('escena_lottie'));
  return lottie.controller!.value * lottie.composition!.durationFrames;
}

/// Qué frase está a la vista.
int frase(WidgetTester tester) {
  final vistas = [
    for (var i = 0; i < 3; i++)
      if (clave('frase_$i').evaluate().isNotEmpty &&
          tester.widget<AnimatedOpacity>(clave('frase_$i')).opacity == 1)
        i,
  ];
  return vistas.single;
}

void va(WidgetTester tester, int queFrase, double queFotograma) {
  expect(frase(tester), queFrase);
  expect(fotograma(tester), closeTo(queFotograma, 0.01));
}

String pista(WidgetTester tester) =>
    tester.widget<Text>(clave('pasos_pista')).data!;

Future<void> tocar(WidgetTester tester, Finder donde) async {
  await tester.tap(donde);
  await contar(tester);
}

/// Deja que se lea la frase y el dibujo acabe su paso.
Future<void> contar(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await asentar(tester);
  }
}

/// Un punto del dibujo, que mide 100 × 100.
Offset punto(WidgetTester tester, double x, double y) {
  final r = tester.getRect(find.byType(EscenaPorPasos));
  return r.topLeft + Offset(r.width * x / 100, r.height * y / 100);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('cada toque trae la frase y el trozo de dibujo siguientes; al '
      'acabar, pasa de tarjeta', (tester) async {
    pantalla(tester, tamano: const Size(390, 780));
    await abrir(tester);
    expect(frase(tester), 0);
    expect(fotograma(tester), closeTo(14, 0.01));
    expect(pista(tester), 'Toca donde quieras para seguir.');
    // En el titular, en el dibujo y en la frase: vale en todas partes.
    await tocar(tester, find.text('Tres farolas'));
    expect(frase(tester), 1);
    expect(fotograma(tester), closeTo(29, 0.01));
    await tocar(tester, find.byType(EscenaPorPasos));
    expect(frase(tester), 2);
    expect(fotograma(tester), closeTo(59, 0.02));
    await tocar(tester, clave('pasos_pista'));
    expect(find.text('Una farola no hace verano'), findsOneWidget);
    expect(find.byType(PaginaPorPasos), findsNothing);
  });

  testWidgets('el dibujo espera a que se empiece a leer la frase', (
    tester,
  ) async {
    pantalla(tester);
    await abrir(tester);
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(clave('pildora_siguiente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // La frase ya está; el dibujo sigue donde estaba.
    va(tester, 1, 14);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 4));
    va(tester, 1, 29);
  });

  testWidgets('tocando deprisa, el paso de antes sale acabado', (tester) async {
    pantalla(tester);
    await abrir(tester, contada: false);
    await tester.tap(clave('pildora_siguiente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // El primero no había terminado: mientras se lee el segundo, no se ve a medias.
    va(tester, 1, 14);
    await contar(tester);
  });

  testWidgets('en un móvil alto, la frase va pegada a su dibujo', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(393, 852));
    await abrir(tester);
    final dibujo = tester.getRect(clave('escena_lottie'));
    final frase = tester.getRect(clave('frase_0'));
    expect(frase.top - dibujo.bottom, lessThan(48));
  });

  testWidgets('se para al acabar el paso, sin seguir con el siguiente', (
    tester,
  ) async {
    pantalla(tester);
    await abrir(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(fotograma(tester), closeTo(14, 0.01));
  });

  testWidgets('los botones van paso a paso, y atrás sale ya contado', (
    tester,
  ) async {
    pantalla(tester);
    await abrir(tester);
    BarraSegmentos barra() => tester.widget(clave('pildora_progreso'));
    expect(barra().hechos, 2);
    expect(barra().ultimo, closeTo(1 / 3, 1e-9));
    await tocar(tester, clave('pildora_siguiente'));
    expect(barra().hechos, 2);
    expect(barra().ultimo, closeTo(2 / 3, 1e-9));
    await tocar(tester, clave('pildora_siguiente'));
    expect(barra().hechos, 2);
    expect(barra().ultimo, 1);
    await tester.tap(clave('pildora_anterior'));
    await tester.pump();
    expect(frase(tester), 1);
    // Sin contarlo otra vez.
    expect(fotograma(tester), closeTo(29, 0.01));
    await tocar(tester, clave('pildora_anterior'));
    expect(frase(tester), 0);
    await tocar(tester, clave('pildora_anterior'));
    expect(find.text(resumenPrueba().gancho), findsOneWidget);
  });

  testWidgets('al volver de la tarjeta siguiente, está donde se dejó', (
    tester,
  ) async {
    pantalla(tester);
    await abrir(tester);
    for (var i = 0; i < 3; i++) {
      await tocar(tester, clave('pildora_siguiente'));
    }
    expect(find.byType(PaginaPorPasos), findsNothing);
    await tocar(tester, clave('pildora_anterior'));
    expect(frase(tester), 2);
    expect(fotograma(tester), closeTo(59, 0.02));
    // Y al pasar otra vez por ella desde atrás, empieza de nuevo.
    await tester.drag(find.byType(PageView), const Offset(250, 0));
    await asentar(tester);
    await tocar(tester, clave('pildora_siguiente'));
    expect(frase(tester), 0);
  });

  testWidgets('deslizar pasa de tarjeta entera', (tester) async {
    pantalla(tester);
    await abrir(tester);
    await tester.drag(find.byType(PageView), const Offset(-250, 0));
    await asentar(tester);
    expect(find.text('Una farola no hace verano'), findsOneWidget);
  });

  testWidgets('con «reducir movimiento», cada paso sale acabado', (
    tester,
  ) async {
    pantalla(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await abrir(tester);
    expect(fotograma(tester), closeTo(14, 0.01));
    await tester.tap(clave('pildora_siguiente'));
    await tester.pump();
    expect(fotograma(tester), closeTo(29, 0.01));
    expect(frase(tester), 1);
  });

  testWidgets(
    'sin tantos párrafos como pasos, es una tarjeta de las de antes',
    (tester) async {
      pantalla(tester);
      await abrir(tester, pildora: pildoraPorPasos(parrafos: 2));
      expect(find.byType(PaginaPorPasos), findsNothing);
      expect(clave('visual_pausar'), findsOneWidget);
      expect(find.textContaining('la segunda'), findsOneWidget);
      await tocar(tester, clave('pildora_siguiente'));
      expect(find.text('Una farola no hace verano'), findsOneWidget);
    },
  );

  group('los juegos', () {
    testWidgets('tocar una zona salta a su tramo, y no pasa de paso', (
      tester,
    ) async {
      pantalla(tester);
      await abrir(tester, pildora: pildoraPorPasos(juego: juegoZonas));
      expect(pista(tester), 'Toca donde quieras para seguir.');
      await tocar(tester, clave('pildora_siguiente'));
      expect(pista(tester), 'Toca una farola.');
      // Fallar por poco, sin haber jugado, no se lleva la tarjeta.
      await tester.tapAt(punto(tester, 50, 20));
      await asentar(tester);
      va(tester, 1, 29);
      await tester.tapAt(punto(tester, 25, 85));
      await asentar(tester);
      va(tester, 1, 39);
      expect(pista(tester), 'Prueba la otra, o sigue.');
      await tester.tapAt(punto(tester, 75, 85));
      await asentar(tester);
      va(tester, 1, 49);
      // Ya jugado, tocar fuera sigue.
      await tester.tapAt(punto(tester, 50, 20));
      await asentar(tester);
      expect(frase(tester), 2);
      expect(pista(tester), 'Toca donde quieras para seguir.');
    });

    testWidgets('se puede seguir sin jugar', (tester) async {
      pantalla(tester);
      await abrir(tester, pildora: pildoraPorPasos(juego: juegoZonas));
      await tocar(tester, clave('pildora_siguiente'));
      await tocar(tester, clave('pildora_siguiente'));
      expect(frase(tester), 2);
      await tocar(tester, clave('pildora_anterior'));
      expect(pista(tester), 'Toca una farola.');
      await tocar(tester, clave('pasos_pista'));
      expect(frase(tester), 2);
    });

    testWidgets('el dedo elige el fotograma y no pasa de tarjeta', (
      tester,
    ) async {
      pantalla(tester);
      await abrir(tester, pildora: pildoraPorPasos(juego: juegoDedo));
      expect(pista(tester), 'Lleva la luz con el dedo.');
      final gesto = await tester.startGesture(punto(tester, 50, 80));
      await tester.pump();
      expect(fotograma(tester), closeTo(34.5, 0.01));
      expect(pista(tester), 'Muévela si quieres. O sigue.');
      await gesto.moveTo(punto(tester, 90, 80));
      await tester.pump();
      expect(fotograma(tester), closeTo(39, 0.01));
      // Se sale por la izquierda: se queda en el principio.
      await gesto.moveTo(punto(tester, -20, 80));
      await tester.pump();
      expect(fotograma(tester), closeTo(30, 0.01));
      await gesto.up();
      await asentar(tester);
      va(tester, 0, 30);
      // Por encima de donde se coge, un toque es un toque.
      await tester.tapAt(punto(tester, 50, 20));
      await asentar(tester);
      expect(frase(tester), 1);
    });

    testWidgets('un dedo lo enseña una vez, y se va', (tester) async {
      pantalla(tester);
      await abrir(
        tester,
        pildora: pildoraPorPasos(juego: juegoDedo),
        contada: false,
      );
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(milliseconds: 1100));
      expect(clave('escena_dedo'), findsOneWidget);
      expect(fotograma(tester), greaterThan(31));
      await tester.pump(const Duration(seconds: 3));
      expect(clave('escena_dedo'), findsNothing);
      expect(fotograma(tester), closeTo(30, 0.01));
      expect(pista(tester), 'Lleva la luz con el dedo.');
      await tester.pump(const Duration(seconds: 5));
      expect(clave('escena_dedo'), findsNothing);
    });

    testWidgets('con TalkBack, un botón por zona y solo la frase de ahora', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      pantalla(tester);
      await abrir(tester, pildora: pildoraPorPasos(juego: juegoZonas));
      expect(find.semantics.byLabel('Se enciende la primera.'), findsOne);
      expect(find.semantics.byLabel('Y se apagan las tres.'), findsNothing);
      await tocar(tester, clave('pildora_siguiente'));
      final zona = find.semantics.byLabel('Dos');
      expect(zona, findsOne);
      tester.semantics.tap(zona);
      await asentar(tester);
      expect(fotograma(tester), closeTo(49, 0.01));
      expect(frase(tester), 1);
      semantica.dispose();
    });

    testWidgets('con TalkBack, el dedo se sube y se baja', (tester) async {
      final semantica = tester.ensureSemantics();
      pantalla(tester);
      await abrir(tester, pildora: pildoraPorPasos(juego: juegoDedo));
      final barra = find.semantics.byAction(SemanticsAction.increase);
      expect(barra, findsOne);
      tester.semantics.increase(barra);
      await tester.pump();
      expect(fotograma(tester), closeTo(30.9, 0.01));
      semantica.dispose();
    });
  });

  group('la escena es de noche en cualquier papel', () {
    /// El marco: su color y si se separa de los bordes.
    (Color?, bool) marco(WidgetTester tester) {
      final caja = tester.widget<Container>(
        find
            .ancestor(
              of: find.byType(EscenaPorPasos),
              matching: find.byType(Container),
            )
            .first,
      );
      return ((caja.decoration! as ShapeDecoration).color, caja.margin != null);
    }

    for (final (identidad, papel, enmarcada) in [
      // Su papel ya es esa noche: no se nota.
      ('TEMA_PROFUNDIDAD', Papel.aJuego, false),
      ('TEMA_NEOTOKYO_PLUS', Papel.aJuego, true),
      ('TEMA_DULCE', Papel.oscuro, true),
      ('TEMA_DULCE', Papel.aJuego, true),
      ('TEMA_PROFUNDIDAD', Papel.claro, true),
      ('TEMA_PROFUNDIDAD', Papel.sepia, true),
    ]) {
      testWidgets('$identidad en ${papel.name}, '
          '${enmarcada ? 'en su marco' : 'a sangre'}', (tester) async {
        pantalla(tester, identidad: identidad);
        await abrir(tester, papel: papel);
        expect(marco(tester), (fondoEscena, enmarcada));
        final colores = tester
            .widget<EscenaPorPasos>(find.byType(EscenaPorPasos))
            .colores;
        expect(contraste(colores.texto, fondoEscena), greaterThan(7));
        expect(contraste(colores.acento, fondoEscena), greaterThan(4.49));
        expect(contraste(colores.exito, fondoEscena), greaterThan(2.99));
      });
    }
  });

  group('con la letra de verdad', () {
    setUpAll(cargarLiterata);

    testWidgets(
      'el dibujo va a todo el ancho y no cambia de alto entre pasos',
      (tester) async {
        pantalla(tester, tamano: const Size(360, 640));
        await abrir(tester);
        final antes = tester.getRect(find.byType(EscenaPorPasos));
        expect(clave('pildora_hay_mas'), findsNothing);
        await tocar(tester, clave('pildora_siguiente'));
        expect(tester.getRect(find.byType(EscenaPorPasos)), antes);
        final banda = tester.getSize(
          find
              .ancestor(
                of: find.byType(EscenaPorPasos),
                matching: find.byType(ColoredBox),
              )
              .first,
        );
        expect(banda.width, 360);
      },
    );

    for (final identidad in identidadesPrueba) {
      for (final letra in [1.0, 1.3, 2.0]) {
        testWidgets(
          '$identidad, letra ×$letra, a 320: entera y sin desbordes',
          (tester) async {
            pantalla(tester, identidad: identidad, letra: letra);
            await abrir(tester, pildora: pildoraPorPasos(juego: juegoZonas));
            for (var i = 0; i < 3; i++) {
              expect(tester.takeException(), isNull);
              expect(frase(tester), i);
              // La frase se puede leer entera, bajando si hace falta.
              await tester.scrollUntilVisible(
                clave('pasos_pista'),
                80,
                scrollable: find.descendant(
                  of: find.byType(ConMas),
                  matching: find.byType(Scrollable),
                ),
              );
              await tocar(tester, clave('pildora_siguiente'));
            }
            expect(find.byType(PaginaPorPasos), findsNothing);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
