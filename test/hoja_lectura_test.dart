import 'package:conocimiento_app_mobile/services/ajustes_lectura.dart';
import 'package:conocimiento_app_mobile/services/analytics_conocimiento.dart';
import 'package:conocimiento_app_mobile/theme/letra_lectura.dart';
import 'package:conocimiento_app_mobile/widgets/hoja_lectura.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

Finder clave(String k) => find.byKey(ValueKey(k));

/// Una pantalla con un botón que abre la hoja y, detrás, un texto que se pinta
/// con la letra de lectura elegida.
Future<Montaje> abrirHoja(
  WidgetTester tester, {
  AjustesLectura? ajustes,
}) async {
  final m = Montaje();
  if (ajustes != null) m.servicios.lectura.value = ajustes;
  await tester.pumpWidget(
    m.app(
      Scaffold(
        body: Builder(
          builder: (context) => Column(
            children: [
              ValueListenableBuilder<AjustesLectura>(
                valueListenable: m.servicios.lectura,
                builder: (_, a, _) => Text(
                  'detrás',
                  key: const ValueKey('detras'),
                  style: LetraLectura(Colors.black, factor: a.factor).cuerpo,
                ),
              ),
              TextButton(
                key: const ValueKey('abrir'),
                onPressed: () => HojaLectura.mostrar(context),
                child: const Text('abrir'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.tap(clave('abrir'));
  await asentar(tester);
  return m;
}

double? tamanoDetras(WidgetTester tester) =>
    tester.widget<Text>(clave('detras')).style?.fontSize;

void main() {
  late List<String> eventos;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    eventos = [];
    AnalyticsConocimiento.enviarEvento = (nombre, parametros) async {
      eventos.add('$nombre $parametros');
    };
  });
  tearDown(AnalyticsConocimiento.restaurar);

  testWidgets(
    'los topes: en el 1.º no hay más pequeña; en el 5.º, más grande',
    (tester) async {
      pantalla(tester);
      final m = await abrirHoja(tester, ajustes: const AjustesLectura(paso: 0));
      IconButton boton(Key k) => tester.widget<IconButton>(find.byKey(k));
      expect(boton(HojaLectura.claveMenor).onPressed, isNull);
      expect(boton(HojaLectura.claveMayor).onPressed, isNotNull);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(HojaLectura.claveMayor));
        await tester.pump();
      }
      expect(m.servicios.lectura.value.paso, 4);
      expect(boton(HojaLectura.claveMayor).onPressed, isNull);
      expect(boton(HojaLectura.claveMenor).onPressed, isNotNull);
      // Un toque más no pasa del tope.
      await tester.tap(find.byKey(HojaLectura.claveMayor), warnIfMissed: false);
      await tester.pump();
      expect(m.servicios.lectura.value.paso, 4);
    },
  );

  testWidgets('lo que hay detrás cambia mientras se elige, sin cerrar', (
    tester,
  ) async {
    pantalla(tester);
    final m = await abrirHoja(tester);
    expect(tamanoDetras(tester), 20);
    await tester.tap(find.byKey(HojaLectura.claveMayor));
    await tester.pump();
    expect(tamanoDetras(tester), 23);
    await tester.tap(find.byKey(HojaLectura.claveMenor));
    await tester.tap(find.byKey(HojaLectura.claveMenor));
    await tester.pump();
    expect(tamanoDetras(tester), 17);
    await tester.tap(find.byKey(HojaLectura.clavePapel(Papel.sepia)));
    await tester.pump();
    expect(m.servicios.lectura.value.papel, Papel.sepia);
    // La hoja sigue abierta.
    expect(find.text('Tamaño y fondo'), findsOneWidget);
  });

  testWidgets('TalkBack: botones con nombre, «Tamaño 2 de 5» y la elegida '
      'seleccionada', (tester) async {
    pantalla(tester);
    final asa = tester.ensureSemantics();
    await abrirHoja(tester, ajustes: const AjustesLectura(papel: Papel.sepia));
    // Lo que TalkBack dice de un botón: su etiqueta o su tooltip.
    String dicho(Key k) {
      final d = tester.getSemantics(find.byKey(k)).getSemanticsData();
      return '${d.label}|${d.tooltip}';
    }

    expect(dicho(HojaLectura.claveMenor), contains('Letra más pequeña'));
    expect(dicho(HojaLectura.claveMayor), contains('Letra más grande'));
    expect(find.bySemanticsLabel('Tamaño 2 de 5'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(HojaLectura.clavePapel(Papel.sepia))),
      isSemantics(label: 'Sepia', isButton: true, isSelected: true),
    );
    for (final (p, nombre) in [
      (Papel.aJuego, 'Como la app'),
      (Papel.claro, 'Claro'),
      (Papel.oscuro, 'Oscuro'),
    ]) {
      expect(
        tester.getSemantics(find.byKey(HojaLectura.clavePapel(p))),
        isSemantics(label: nombre, isButton: true, isSelected: false),
      );
    }
    await tester.tap(find.byKey(HojaLectura.claveMayor));
    await tester.pump();
    expect(find.bySemanticsLabel('Tamaño 3 de 5'), findsOneWidget);
    asa.dispose();
  });

  testWidgets('bajar la hoja la cierra; se mide una vez y con lo elegido', (
    tester,
  ) async {
    pantalla(tester);
    await abrirHoja(tester);
    await tester.tap(find.byKey(HojaLectura.claveMayor));
    await tester.tap(find.byKey(HojaLectura.clavePapel(Papel.oscuro)));
    await tester.pump();
    expect(eventos, isEmpty);
    await tester.drag(find.text('Tamaño y fondo'), const Offset(0, 600));
    await asentar(tester);
    expect(find.text('Tamaño y fondo'), findsNothing);
    expect(eventos, ['lectura_ajuste {paso: 2, papel: oscuro}']);
  });

  testWidgets('cerrarla sin cambiar nada no mide', (tester) async {
    pantalla(tester);
    await abrirHoja(tester);
    await tester.drag(find.text('Tamaño y fondo'), const Offset(0, 600));
    await asentar(tester);
    expect(find.text('Tamaño y fondo'), findsNothing);
    expect(eventos, isEmpty);
  });

  testWidgets('cambiar y volver a lo de antes tampoco mide', (tester) async {
    pantalla(tester);
    await abrirHoja(tester);
    await tester.tap(find.byKey(HojaLectura.claveMayor));
    await tester.tap(find.byKey(HojaLectura.claveMenor));
    await tester.pump();
    await tester.drag(find.text('Tamaño y fondo'), const Offset(0, 600));
    await asentar(tester);
    expect(eventos, isEmpty);
  });

  for (final identidad in identidadesPrueba) {
    testWidgets('$identidad, letra ×2 a 320: sin desbordes y con las cuatro '
        'muestras', (tester) async {
      pantalla(tester, identidad: identidad, letra: 2);
      await abrirHoja(tester);
      expect(tester.takeException(), isNull);
      for (final p in Papel.values) {
        expect(find.byKey(HojaLectura.clavePapel(p)), findsOneWidget);
      }
      // Con letra grande, de dos en dos.
      final a = tester.getTopLeft(
        find.byKey(HojaLectura.clavePapel(Papel.aJuego)),
      );
      final claro = tester.getTopLeft(
        find.byKey(HojaLectura.clavePapel(Papel.claro)),
      );
      final sepia = tester.getTopLeft(
        find.byKey(HojaLectura.clavePapel(Papel.sepia)),
      );
      expect(claro.dy, a.dy);
      expect(sepia.dy, greaterThan(a.dy));
      await tester.tap(find.byKey(HojaLectura.claveMayor));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('con letra normal, las cuatro muestras en una fila del mismo '
      'ancho', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    await abrirHoja(tester);
    final r = [
      for (final p in Papel.values)
        tester.getRect(find.byKey(HojaLectura.clavePapel(p))),
    ];
    for (final x in r) {
      expect(x.width, closeTo(r.first.width, 0.5));
      expect(x.top, r.first.top);
    }
  });
}
