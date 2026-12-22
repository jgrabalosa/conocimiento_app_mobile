import 'dart:async';

import 'package:conocimiento_app_mobile/models/hoy.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/primera_pildora.dart';
import 'package:conocimiento_app_mobile/screens/entrada_screen.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/hoy_screen.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/analytics_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/widgets/dibujo_portada.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

/// Un servidor que tarda en contestar `primeras()` hasta que se le dice.
class _ApiLenta extends ApiFalsa {
  final Completer<void> puerta = Completer();

  @override
  Future<List<PrimeraPildora>> primeras() async {
    await puerta.future;
    return super.primeras();
  }
}

PrimeraPildora _primera(
  int id,
  String rama,
  String color, {
  String gancho = '',
  String? svg,
}) => PrimeraPildora(
  pildora: PildoraResumen(
    id: id,
    titulo: 'Título $id',
    gancho: gancho,
    minutos: 2,
    rama: RamaRef(id: id, codigo: 'mente', nombre: rama, color: color),
  ),
  portadaSvg: svg,
);

final _tres = [
  _primera(11, 'Filosofía', '#E0A030', gancho: 'Gancho uno'),
  _primera(12, 'Física', '#2D6CDF', gancho: 'Gancho dos', svg: svgPrueba),
  _primera(13, 'Historia', '#8C7BD6', gancho: 'Gancho tres'),
];

Finder _portada(int id) => find.byKey(ValueKey('entrada_portada_$id'));
final _vamos = find.byKey(const ValueKey('entrada_vamos'));

Montaje _montaje({List<PrimeraPildora>? primeras, int? siguiente = 3}) {
  final m = Montaje();
  m.api.primerasDadas = primeras ?? _tres;
  if (siguiente != null) m.api.hoyDado = Hoy(siguiente: resumenPrueba());
  m.api.pildorasDadas = {
    3: pildoraPrueba(),
    11: pildoraPrueba(id: 11),
    12: pildoraPrueba(id: 12),
    13: pildoraPrueba(id: 13),
  };
  return m;
}

Future<void> _arrancar(WidgetTester tester, Montaje m) async {
  await tester.pumpWidget(m.app(const HomeShell(abrirPrimera: true)));
  await asentar(tester);
}

Future<void> _vamosYEsperar(WidgetTester tester) async {
  await tester.tap(_vamos);
  await asentar(tester);
}

void main() {
  final eventos = <String>[];

  setUp(() {
    eventos.clear();
    AnalyticsConocimiento.enviarEvento = (nombre, parametros) async {
      eventos.add('$nombre $parametros');
    };
    faseMascotaNotifier.value = null;
    nombreMascotaNotifier.value = null;
  });

  tearDown(() {
    AnalyticsConocimiento.restaurar();
    faseMascotaNotifier.value = null;
    nombreMascotaNotifier.value = null;
  });

  group('con tres portadas', () {
    testWidgets('Nori, «Vamos» y tres tarjetas; la segunda se abre y las '
        'otras van a Para leer', (tester) async {
      pantalla(tester);
      final l = await textos();
      final m = _montaje();
      await _arrancar(tester, m);

      expect(find.byType(EntradaScreen), findsOneWidget);
      expect(find.text(l.entradaTitulo), findsOneWidget);
      expect(find.text(l.entradaTexto), findsOneWidget);
      expect(find.byType(PildoraScreen), findsNothing);
      expect(m.api.llamadas, contains('primeras'));

      await _vamosYEsperar(tester);
      expect(find.text(l.entradaElige), findsOneWidget);
      expect(find.text(l.entradaEligeTexto), findsOneWidget);
      final y = [
        for (final i in [11, 12, 13]) tester.getTopLeft(_portada(i)).dy,
      ];
      expect(y[0] < y[1] && y[1] < y[2], isTrue, reason: 'en su orden');

      await tester.tap(_portada(12));
      await asentar(tester);
      expect(find.byType(PildoraScreen), findsOneWidget);
      expect(find.byType(EntradaScreen), findsNothing);
      expect(m.api.llamadas, contains('pildora 12'));
      expect(
        m.api.llamadas.where((c) => c.startsWith('ponerEnCola')).toList(),
        ['ponerEnCola 11', 'ponerEnCola 13'],
      );
      expect(eventos, ['entrada_elegida {pildora: 12, posicion: 2}']);

      await tester.tap(find.byTooltip(l.pildoraCerrar));
      await asentar(tester);
      expect(find.byType(PildoraScreen), findsNothing);
      expect(find.byType(EntradaScreen), findsNothing);
      expect(find.byType(HoyScreen), findsOneWidget);
    });

    testWidgets('Hoy se entera de lo guardado', (tester) async {
      pantalla(tester);
      final m = _montaje();
      await _arrancar(tester, m);
      final antes = m.servicios.cambios.value;
      await _vamosYEsperar(tester);
      await tester.tap(_portada(11));
      await asentar(tester);
      expect(m.servicios.cambios.value, greaterThan(antes));
    });

    testWidgets('dos toques seguidos no abren dos', (tester) async {
      pantalla(tester);
      final m = _montaje();
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      await tester.tap(_portada(11));
      await tester.tap(_portada(13), warnIfMissed: false);
      await asentar(tester);
      expect(find.byType(PildoraScreen), findsOneWidget);
      expect(m.api.llamadas.where((c) => c.startsWith('pildora ')).length, 1);
      expect(
        m.api.llamadas.where((c) => c.startsWith('ponerEnCola')).length,
        2,
      );
      expect(eventos.length, 1);
    });

    testWidgets('si una ponerEnCola falla no se ve ni para nada', (
      tester,
    ) async {
      pantalla(tester);
      final m = _montaje();
      m.api.errores['ponerEnCola'] = sinRed;
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      await tester.tap(_portada(13));
      await asentar(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(PildoraScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      // Las dos se intentaron, aunque la primera fallara.
      expect(
        m.api.llamadas.where((c) => c.startsWith('ponerEnCola')).length,
        2,
      );
    });

    testWidgets('atrás: en las portadas, a Nori; en Nori, a Hoy', (
      tester,
    ) async {
      pantalla(tester);
      final l = await textos();
      final m = _montaje();
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      expect(find.text(l.entradaElige), findsOneWidget);

      await tester.binding.handlePopRoute();
      await asentar(tester);
      expect(find.text(l.entradaTitulo), findsOneWidget);
      expect(find.text(l.entradaElige), findsNothing);
      expect(find.byType(EntradaScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await asentar(tester);
      expect(find.byType(EntradaScreen), findsNothing);
      expect(find.byType(HoyScreen), findsOneWidget);
      expect(find.byType(PildoraScreen), findsNothing);
    });

    testWidgets('TalkBack la lee como un botón con rama, minutos y gancho', (
      tester,
    ) async {
      pantalla(tester);
      final asistencia = tester.ensureSemantics();
      final m = _montaje();
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      final nodo = tester.getSemantics(
        find.bySemanticsLabel('Filosofía, 2 min, Gancho uno'),
      );
      expect(nodo.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(nodo.getSemanticsData().flagsCollection.isButton, isTrue);
      asistencia.dispose();
    });

    testWidgets('sin gancho, el título', (tester) async {
      pantalla(tester);
      final m = _montaje(
        primeras: [
          _primera(11, 'Filosofía', '#E0A030'),
          _primera(12, 'Física', '#2D6CDF', gancho: 'Gancho dos'),
          _primera(13, 'Historia', '#8C7BD6', gancho: 'Gancho tres'),
        ],
      );
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      expect(find.text('Título 11'), findsOneWidget);
    });
  });

  group('con menos de tres', () {
    testWidgets('con dos, el texto de dos', (tester) async {
      pantalla(tester);
      final l = await textos();
      final m = _montaje(primeras: _tres.take(2).toList());
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      expect(find.text(l.entradaEligeTextoDos), findsOneWidget);
      expect(find.text(l.entradaEligeTexto), findsNothing);
      expect(_portada(13), findsNothing);
      await tester.tap(_portada(12));
      await asentar(tester);
      expect(
        m.api.llamadas.where((c) => c.startsWith('ponerEnCola')).toList(),
        ['ponerEnCola 11'],
      );
    });

    testWidgets('con más de tres se enseñan tres', (tester) async {
      pantalla(tester);
      final m = _montaje(
        primeras: [
          ..._tres,
          _primera(14, 'Otra', '#2D6CDF', gancho: 'Cuatro'),
        ],
      );
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      expect(_portada(13), findsOneWidget);
      expect(_portada(14), findsNothing);
    });

    testWidgets('con una, se abre hoy().siguiente', (tester) async {
      pantalla(tester);
      final m = _montaje(primeras: [_tres.first]);
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      expect(find.byType(PildoraScreen), findsOneWidget);
      expect(find.byType(EntradaScreen), findsNothing);
      expect(m.api.llamadas, contains('pildora 3'));
      expect(m.api.llamadas.where((c) => c.startsWith('ponerEnCola')), isEmpty);
      expect(eventos, isEmpty);
    });

    testWidgets('con el servidor sin actualizar (404 y 400), igual', (
      tester,
    ) async {
      for (final codigo in [404, 400]) {
        pantalla(tester);
        final m = _montaje();
        m.api.errores['primeras'] = errorApi(MotivoError.otro, codigo: codigo);
        await _arrancar(tester, m);
        await _vamosYEsperar(tester);
        expect(find.byType(PildoraScreen), findsOneWidget, reason: '$codigo');
        expect(m.api.llamadas, contains('pildora 3'));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('sin red, igual y sin error a la vista', (tester) async {
      pantalla(tester);
      final m = _montaje();
      m.api.errores['primeras'] = sinRed;
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      expect(find.byType(PildoraScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('si tarda más de tres segundos, igual', (tester) async {
      pantalla(tester);
      final api = _ApiLenta();
      final m = Montaje(api: api);
      api.primerasDadas = _tres;
      api.hoyDado = Hoy(siguiente: resumenPrueba());
      api.pildorasDadas = {3: pildoraPrueba()};
      await _arrancar(tester, m);
      await tester.tap(_vamos);
      await tester.pump(const Duration(seconds: 2));
      // Esperando: sigue en Nori y el botón no se deja pulsar otra vez.
      expect(find.byType(EntradaScreen), findsOneWidget);
      expect(find.byType(PildoraScreen), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await asentar(tester);
      expect(find.byType(PildoraScreen), findsOneWidget);
      expect(api.llamadas, contains('pildora 3'));
      api.puerta.complete();
      await asentar(tester);
      expect(find.byType(PildoraScreen), findsOneWidget);
    });

    testWidgets('si llegan antes de tres segundos, se enseñan', (tester) async {
      pantalla(tester);
      final l = await textos();
      final api = _ApiLenta();
      final m = Montaje(api: api);
      api.primerasDadas = _tres;
      await _arrancar(tester, m);
      await tester.tap(_vamos);
      await tester.pump(const Duration(seconds: 1));
      api.puerta.complete();
      await asentar(tester);
      expect(find.text(l.entradaElige), findsOneWidget);
    });

    testWidgets('sin siguiente en Hoy, se cierra y queda Hoy', (tester) async {
      pantalla(tester);
      final m = _montaje(primeras: [], siguiente: null);
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      expect(find.byType(EntradaScreen), findsNothing);
      expect(find.byType(PildoraScreen), findsNothing);
      expect(find.byType(HoyScreen), findsOneWidget);
    });

    testWidgets('sin red en Hoy también se cierra', (tester) async {
      pantalla(tester);
      final m = _montaje(primeras: []);
      m.api.errores['hoy'] = sinRed;
      await _arrancar(tester, m);
      await _vamosYEsperar(tester);
      expect(find.byType(EntradaScreen), findsNothing);
      expect(find.byType(HoyScreen), findsOneWidget);
    });
  });

  group('Nori', () {
    testWidgets('el huevo se cuenta solo con la fase HUEVO', (tester) async {
      pantalla(tester);
      final l = await textos();
      final m = _montaje();
      await _arrancar(tester, m);
      expect(find.text(l.entradaHuevo), findsOneWidget, reason: 'sin fase');

      faseMascotaNotifier.value = 'HUEVO';
      await tester.pump();
      expect(find.text(l.entradaHuevo), findsOneWidget);

      faseMascotaNotifier.value = 'CRIA';
      await tester.pump();
      expect(find.text(l.entradaHuevo), findsNothing);
      expect(find.text(l.entradaTitulo), findsOneWidget);
    });

    testWidgets('si Nori tiene nombre, el título lo usa', (tester) async {
      pantalla(tester);
      final l = await textos();
      final m = _montaje();
      await _arrancar(tester, m);
      expect(find.text(l.entradaTitulo), findsOneWidget);
      nombreMascotaNotifier.value = 'Tuco';
      await tester.pump();
      expect(find.text(l.entradaTituloNombre('Tuco')), findsOneWidget);
      expect(find.text(l.entradaTitulo), findsNothing);
    });

    testWidgets('el botón de Nori sale en la pantalla y no hay AppBar', (
      tester,
    ) async {
      pantalla(tester);
      final m = _montaje();
      await _arrancar(tester, m);
      expect(find.byType(AppBar), findsNothing);
      expect(
        tester.getBottomLeft(_vamos).dy,
        greaterThan(tester.view.physicalSize.height - 120),
      );
    });
  });

  group('de otro modo', () {
    testWidgets('ya no se abre sola una píldora tras la bienvenida', (
      tester,
    ) async {
      pantalla(tester);
      final m = _montaje();
      await _arrancar(tester, m);
      expect(find.byType(PildoraScreen), findsNothing);
      expect(m.api.llamadas, isNot(contains('pildora 3')));
    });
  });

  for (final id in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('$id, letra ×$letra, a 320: sin desbordes y con contraste', (
        tester,
      ) async {
        pantalla(tester, identidad: id, letra: letra);
        final m = _montaje();
        await _arrancar(tester, m);
        expect(tester.takeException(), isNull, reason: 'Nori');
        await _vamosYEsperar(tester);
        expect(tester.takeException(), isNull, reason: 'portadas');
        for (final p in _tres) {
          final material = tester.widget<Material>(_portada(p.pildora.id));
          final tinta = tester
              .widget<Text>(find.text(p.pildora.gancho))
              .style!
              .color!;
          expect(
            contraste(tinta, material.color!),
            greaterThanOrEqualTo(4.5),
            reason: '${p.pildora.rama!.nombre} en $id',
          );
        }
        // Con la letra grande o a 320, la tarjeta se queda sin dibujo.
        expect(find.byType(DibujoPortada), findsNothing);
      });
    }
  }

  testWidgets('a 390 × 844 con letra ×1 las tres portadas se ven sin bajar', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = _montaje();
    await _arrancar(tester, m);
    await _vamosYEsperar(tester);
    final alto = tester.view.physicalSize.height;
    for (final id in [11, 12, 13]) {
      expect(tester.getBottomLeft(_portada(id)).dy, lessThanOrEqualTo(alto));
    }
    expect(find.byType(Scrollable), findsOneWidget);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scroll.position.maxScrollExtent, 0);
  });

  testWidgets('con letra ×2 y a 320 se puede bajar hasta la última', (
    tester,
  ) async {
    pantalla(tester, letra: 2, tamano: const Size(320, 640));
    final m = _montaje();
    await _arrancar(tester, m);
    await _vamosYEsperar(tester);
    await tester.scrollUntilVisible(_portada(13), 100);
    expect(_portada(13), findsOneWidget);
  });
}
