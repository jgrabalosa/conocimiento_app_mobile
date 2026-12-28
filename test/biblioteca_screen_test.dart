import 'dart:async';

import 'package:conocimiento_app_mobile/models/biblioteca.dart';
import 'package:conocimiento_app_mobile/models/pestana.dart';
import 'package:conocimiento_app_mobile/screens/biblioteca_screen.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/widgets/celda_pildora.dart';
import 'package:conocimiento_app_mobile/widgets/coleccion_subtema.dart';
import 'package:conocimiento_app_mobile/widgets/hoja_temas.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

Finder _clave(String c) => find.byKey(ValueKey(c));

TemaColeccion _tema(int id, String nombre, List<Coleccion> colecciones) =>
    TemaColeccion(
      id: id,
      codigo: 'filosofia',
      nombre: nombre,
      color: '#D9663F',
      colecciones: colecciones,
    );

/// Farolas (4 leídas, 2 por leer y 6 tapadas; ids 1 a 12), Mesas sin nada
/// (21 a 24) y Bancos, apagado, con una leída (31 a 34).
Biblioteca _llena() => Biblioteca(
  porLeer: const [6, 5],
  temas: [
    _tema(1, 'Filosofía', [
      coleccionPrueba(portadaSvg: svgPrueba),
      coleccionPrueba(
        id: 8,
        titulo: 'Bancos',
        elegido: false,
        leidas: 1,
        porLeer: 0,
        tapadas: 3,
        desde: 31,
      ),
    ]),
    _tema(2, 'Productividad', [
      coleccionPrueba(
        id: 5,
        titulo: 'Mesas',
        leidas: 0,
        porLeer: 0,
        tapadas: 4,
        desde: 21,
      ),
    ]),
  ],
);

void main() {
  late Montaje m;

  setUp(() {
    m = Montaje();
    m.api
      ..bibliotecaDada = _llena()
      ..temasDados = temasPrueba();
  });

  Future<void> montar(
    WidgetTester tester, {
    bool activa = true,
    Size tamano = const Size(400, 2400),
  }) async {
    pantalla(tester, tamano: tamano);
    await tester.pumpWidget(m.pestana(BibliotecaScreen(activa: activa)));
    await asentar(tester);
  }

  Future<void> tocar(WidgetTester tester, Finder que) async {
    await tester.ensureVisible(que);
    await tester.tap(que);
    await asentar(tester);
  }

  int pedidas() => m.api.llamadas.where((l) => l == 'biblioteca').length;

  testWidgets('cada subtema con su cuenta, sus medallas, lo suyo y lo tapado', (
    tester,
  ) async {
    await montar(tester);
    final farolas = _clave('coleccion_4');
    Finder dentro(Finder f) => find.descendant(of: farolas, matching: f);
    expect(dentro(find.text('Farolas')), findsOneWidget);
    expect(dentro(find.text('4/12')), findsOneWidget);
    expect(
      tester.widget<BarraProgreso>(dentro(find.byType(BarraProgreso))).valor,
      closeTo(4 / 12, 0.001),
    );
    expect(
      [
        for (var c = 1; c <= 4; c++)
          tester.widget<MedallaLogro>(dentro(_clave('medalla_$c'))).medalla,
      ],
      [Medalla.bronce, null, null, null],
    );
    expect(dentro(find.byType(CeldaPildora)), findsNWidgets(6));
    expect(dentro(find.byType(CeldaTapada)), findsNWidgets(6));
    expect(dentro(find.text('Píldora 1')), findsOneWidget);
  });

  testWidgets('lo que está a cero, plegado debajo de lo empezado', (
    tester,
  ) async {
    await montar(tester);
    final t = await textos();
    expect(_clave('coleccion_5'), findsNothing);
    expect(find.text('Productividad'), findsNothing);
    final cabecera = find.text(t.bibliotecaSinEmpezar(1));
    expect(
      tester.getTopLeft(cabecera).dy,
      greaterThan(tester.getTopLeft(_clave('coleccion_4')).dy),
    );
    await tocar(tester, cabecera);
    expect(_clave('coleccion_5'), findsOneWidget);
    expect(find.text('0/4'), findsOneWidget);
  });

  group('mientras contesta el servidor', () {
    const copia = '''
{"porLeer": [5], "temas": [{"id": 1, "codigo": "mente", "nombre": "Mente", "subtemas": [
  {"id": 4, "titulo": "Farolas", "elegido": true, "leidas": 0, "total": 3, "medallas": [], "pildoras": [
    {"id": 5, "estado": "POR_LEER", "titulo": "De la copia", "version": 1}]}]}]}''';

    testWidgets('lo guardado, al momento y sin decir que no hay conexión; '
        'después, lo del servidor', (tester) async {
      m.disco.datos['u7_biblioteca.json'] = copia;
      final espera = m.api.esperas['biblioteca'] = Completer<void>();
      await montar(tester);
      expect(_clave('por_leer_5'), findsOneWidget);
      expect(find.text('De la copia'), findsWidgets);
      expect(_clave('biblioteca_sin_conexion'), findsNothing);
      // Sin el servidor no se puede quitar.
      expect(_clave('por_leer_quitar_5'), findsNothing);

      espera.complete();
      await asentar(tester);
      expect(find.text('De la copia'), findsNothing);
      expect(_clave('por_leer_quitar_6'), findsOneWidget);
    });

    testWidgets('si al final no hay red, se dice', (tester) async {
      m.disco.datos['u7_biblioteca.json'] = copia;
      m.api.errores['biblioteca'] = sinRed;
      final espera = m.api.esperas['biblioteca'] = Completer<void>();
      await montar(tester);
      expect(_clave('biblioteca_sin_conexion'), findsNothing);
      espera.complete();
      await asentar(tester);
      expect(_clave('biblioteca_sin_conexion'), findsOneWidget);
    });
  });

  testWidgets('la ✕ quita una de Por leer, sin abrirla, y se puede deshacer', (
    tester,
  ) async {
    await montar(tester);
    final quitar = _clave('por_leer_quitar_6');
    expect(tester.getSize(quitar).shortestSide, greaterThanOrEqualTo(48));
    expect(find.byTooltip('Quitar «Píldora 6» de Por leer'), findsOneWidget);
    final antes = pedidas();
    await tocar(tester, quitar);
    expect(m.api.llamadas, contains('quitarDeCola 6'));
    expect(find.byType(PildoraScreen), findsNothing);
    expect(pedidas(), antes + 1);
    await tester.tap(find.text('Deshacer'));
    await asentar(tester);
    expect(
      m.api.llamadas,
      containsAllInOrder(['quitarDeCola 6', 'ponerEnCola 6', 'biblioteca']),
    );
  });

  testWidgets('el aviso de «Quitada» se va solo aunque no lo toques', (
    tester,
  ) async {
    await montar(tester);
    await tocar(tester, _clave('por_leer_quitar_6'));
    expect(find.text('Deshacer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await asentar(tester);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('si quitarla falla, se dice y sigue ahí', (tester) async {
    m.api.errores['quitarDeCola'] = errorApi(MotivoError.otro);
    await montar(tester);
    await tocar(tester, _clave('por_leer_quitar_6'));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Deshacer'), findsNothing);
    expect(_clave('por_leer_6'), findsOneWidget);
    m.api.errores.clear();
    await tocar(tester, _clave('por_leer_quitar_6'));
    expect(m.api.llamadas.where((l) => l == 'quitarDeCola 6'), hasLength(2));
  });

  testWidgets('tocar una medalla abre Logros en ella, la tenga o no', (
    tester,
  ) async {
    await montar(tester);
    final farolas = _clave('coleccion_4');
    for (final c in [1, 3]) {
      final medalla = find.descendant(
        of: farolas,
        matching: _clave('ver_medalla_$c'),
      );
      final caja = tester.getSize(medalla);
      expect(caja.width, greaterThanOrEqualTo(48));
      expect(caja.height, greaterThanOrEqualTo(48));
      await tester.tap(medalla);
      await asentar(tester);
      final logros = tester.widget<LogrosScreen>(find.byType(LogrosScreen));
      expect((logros.usuarioId, logros.irA), (7, 'CONO_SUBTEMA_4_$c'));
      nordayNavigatorKey.currentState!.pop();
      await asentar(tester);
    }
  });

  testWidgets('TalkBack dice el metal y si la tiene o qué le falta', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await montar(tester);
    final farolas = _clave('coleccion_4');
    Finder medalla(int c) =>
        find.descendant(of: farolas, matching: _clave('ver_medalla_$c'));

    expect(
      tester.getSemantics(medalla(1)),
      matchesSemantics(
        label: 'Medalla de bronce, conseguida',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(medalla(4)),
      matchesSemantics(
        label: 'Medalla de diamante: se gana con 12 píldoras',
        isButton: true,
        hasTapAction: true,
      ),
    );
    semantica.dispose();
  });

  testWidgets('«Por leer», arriba y en su orden; al tocarla se abre', (
    tester,
  ) async {
    m.api.pildorasDadas = {6: pildoraPrueba(id: 6)};
    await montar(tester);
    final seis = tester.getTopLeft(_clave('por_leer_6'));
    final cinco = tester.getTopLeft(_clave('por_leer_5'));
    expect(seis.dx, lessThan(cinco.dx));
    expect(seis.dy, lessThan(tester.getTopLeft(_clave('coleccion_4')).dy));
    await tocar(tester, _clave('por_leer_6'));
    expect(find.byType(PildoraScreen), findsOneWidget);
    expect(m.api.llamadas, contains('pildora 6'));
  });

  testWidgets('una tapada dice cómo se consigue y «Buscarla» lleva a Match', (
    tester,
  ) async {
    await montar(tester);
    final t = await textos();
    await tocar(tester, _clave('tapada_7'));
    expect(find.text(t.tapadaAbierta('Farolas')), findsOneWidget);
    await tocar(tester, _clave('tapada_buscar'));
    expect(m.servicios.soloSubtema.value?.id, 4);
    expect(m.servicios.pestanaPedida.value, PestanaConocimiento.match);
  });

  testWidgets('una que aún no puede salir dice que hay que leer', (
    tester,
  ) async {
    m.api.bibliotecaDada = Biblioteca(
      temas: [
        _tema(1, 'Filosofía', [
          const Coleccion(
            cuenta: subtemaPrueba,
            celdas: [Celda(id: 9, estado: EstadoCelda.tapada, abierta: false)],
          ),
        ]),
      ],
    );
    await montar(tester);
    final t = await textos();
    await tocar(tester, _clave('tapada_9'));
    expect(find.text(t.tapadaCerrada('Farolas')), findsOneWidget);
    // Cerrarla no lleva a ninguna parte.
    await tester.tapAt(const Offset(5, 5));
    await asentar(tester);
    expect(m.servicios.pestanaPedida.value, isNull);
  });

  testWidgets('lo apagado, plegado al final y solo si tiene algo', (
    tester,
  ) async {
    await montar(tester);
    expect(_clave('coleccion_8'), findsNothing);
    final t = await textos();
    await tocar(tester, find.text(t.bibliotecaApagados));
    expect(_clave('coleccion_8'), findsOneWidget);

    m.api.bibliotecaDada = Biblioteca(
      temas: [
        _tema(1, 'Filosofía', [
          coleccionPrueba(),
          coleccionPrueba(
            id: 8,
            elegido: false,
            leidas: 0,
            porLeer: 0,
            tapadas: 3,
            desde: 31,
          ),
        ]),
      ],
    );
    m.servicios.avisarCambio();
    await asentar(tester);
    expect(_clave('biblioteca_apagados'), findsNothing);
  });

  group('los filtros', () {
    testWidgets('«Leídas» enseña solo las leídas, también las de lo apagado', (
      tester,
    ) async {
      await montar(tester);
      await tocar(tester, _clave('filtro_leidas'));
      expect(find.byType(CeldaPildora), findsNWidgets(5));
      expect(find.byType(CeldaTapada), findsNothing);
      expect(_clave('coleccion_8'), findsOneWidget);
      expect(_clave('coleccion_5'), findsNothing);
      expect(find.byType(FilaMedallas), findsNothing);
    });

    testWidgets('«Por leer» y «Guardadas»', (tester) async {
      await montar(tester);
      await tocar(tester, _clave('filtro_porLeer'));
      expect(find.byType(CeldaPildora), findsNWidgets(2));

      await tocar(tester, _clave('filtro_guardadas'));
      final t = await textos();
      expect(find.text(t.bibliotecaSinGuardadasTitulo), findsOneWidget);
      await tocar(tester, _clave('estado_vacio_accion'));
      expect(m.servicios.pestanaPedida.value, PestanaConocimiento.match);
    });

    testWidgets('por tema; sin nada suyo, se puede volver a todos', (
      tester,
    ) async {
      await montar(tester);
      await tocar(tester, _clave('biblioteca_tema'));
      await tocar(tester, _clave('tema_2'));
      expect(_clave('coleccion_5'), findsOneWidget);
      expect(_clave('coleccion_4'), findsNothing);
      expect(_clave('biblioteca_por_leer'), findsNothing);

      await tocar(tester, _clave('filtro_leidas'));
      final t = await textos();
      expect(find.text(t.bibliotecaNadaTema), findsOneWidget);
      await tocar(tester, _clave('estado_vacio_accion'));
      expect(find.byType(CeldaPildora), findsNWidgets(5));
    });

    testWidgets(
      'una sola fila: el tema y lo que se enseña, a la misma altura',
      (tester) async {
        await montar(tester);
        final alturas = {
          for (final c in [
            'biblioteca_tema',
            for (final f in FiltroBiblioteca.values) 'filtro_${f.name}',
          ])
            tester.getCenter(_clave(c)).dy,
        };
        expect(alturas, hasLength(1));
        // Elegido, el botón dice cuál; «Todos los temas» lo suelta.
        await tocar(tester, _clave('biblioteca_tema'));
        await tocar(tester, _clave('tema_1'));
        expect(
          find.descendant(
            of: _clave('biblioteca_tema'),
            matching: find.text('Filosofía'),
          ),
          findsOneWidget,
        );
        await tocar(tester, _clave('biblioteca_tema'));
        await tocar(tester, _clave('tema_todos'));
        expect(find.text('Tema'), findsOneWidget);
      },
    );

    testWidgets('con un solo tema no hay fila de temas', (tester) async {
      m.api.bibliotecaDada = Biblioteca(
        temas: [
          _tema(1, 'Filosofía', [coleccionPrueba()]),
        ],
      );
      await montar(tester);
      expect(_clave('biblioteca_tema'), findsNothing);
    });
  });

  testWidgets('quien llega nuevo ve lo que va a llenar, no un vacío', (
    tester,
  ) async {
    m.api.bibliotecaDada = Biblioteca(
      temas: [
        _tema(1, 'Filosofía', [
          coleccionPrueba(leidas: 0, porLeer: 0, tapadas: 12),
        ]),
      ],
    );
    await montar(tester);
    final t = await textos();
    expect(find.text(t.bibliotecaIntro), findsOneWidget);
    expect(find.byType(CeldaTapada), findsNWidgets(12));
  });

  testWidgets('sin ninguna publicada, se dice', (tester) async {
    m.api.bibliotecaDada = const Biblioteca();
    await montar(tester);
    final t = await textos();
    expect(find.text(t.matchSinPildorasTitulo), findsOneWidget);
  });

  testWidgets('relee si cambia algo; sin verse, al volver', (tester) async {
    await montar(tester);
    expect(pedidas(), 1);
    m.servicios.avisarCambio();
    await asentar(tester);
    expect(pedidas(), 2);

    await montar(tester, activa: false);
    m.servicios.avisarCambio();
    await asentar(tester);
    expect(pedidas(), 2);
    await montar(tester);
    expect(pedidas(), 3);
  });

  testWidgets('si falla al releer, se queda lo que se veía', (tester) async {
    await montar(tester);
    m.api.errores['biblioteca'] = errorApi(MotivoError.otro);
    m.servicios.avisarCambio();
    await asentar(tester);
    expect(_clave('coleccion_4'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
  });

  testWidgets('sin poder cargar, «Reintentar»', (tester) async {
    m.api.errores['biblioteca'] = errorApi(MotivoError.otro);
    await montar(tester);
    m.api.errores.clear();
    await tocar(tester, find.text('Reintentar'));
    expect(_clave('coleccion_4'), findsOneWidget);
  });

  testWidgets('«Tus temas» abre su hoja', (tester) async {
    await montar(tester);
    await tocar(tester, _clave('biblioteca_temas'));
    expect(find.byType(HojaTemas), findsOneWidget);
  });

  testWidgets('TalkBack: cada celda es un botón con lo suyo', (tester) async {
    final asa = tester.ensureSemantics();
    await montar(tester);
    final t = await textos();
    SemanticsData de(String clave) =>
        tester.getSemantics(_clave(clave)).getSemanticsData();
    expect(de('celda_1').label, 'Píldora 1, ${t.bibliotecaLeida}');
    expect(de('celda_5').label, 'Píldora 5, 2 min');
    expect(de('tapada_7').label, t.bibliotecaTapada);
    expect(de('tapada_7').flagsCollection.isButton, isTrue);
    expect(
      find.bySemanticsLabel('Medalla de bronce, conseguida').first,
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('4 de 12 leídas')), findsOneWidget);
    asa.dispose();
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('a 320 en $identidad, letra ×$letra, sin desbordes', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: letra);
        await tester.pumpWidget(
          m.pestana(const BibliotecaScreen(activa: true)),
        );
        await asentar(tester);
        for (var i = 0; i < 12; i++) {
          await tester.drag(find.byType(ListView), const Offset(0, -400));
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
        for (final e in find.byType(CeldaTapada).evaluate()) {
          final r = tester.getSize(find.byElementPredicate((o) => o == e));
          expect(r.width, greaterThanOrEqualTo(48));
          expect(r.height, greaterThanOrEqualTo(48));
        }
      });
    }
  }
}
