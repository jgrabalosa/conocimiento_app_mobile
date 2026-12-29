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
import 'package:norday_flutter_core/norday_flutter_core.dart';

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

  /// La abre con el corazón y la cierra sin leerla.
  Future<void> corazonYCerrar(WidgetTester tester) async {
    await tocar(tester, 'match_si');
    nordayNavigatorKey.currentState!.pop();
    await asentar(tester);
  }

  testWidgets('el corazón la deja por leer y la abre', (tester) async {
    m.api.pildorasDadas = {1: pildoraPrueba(id: 1)};
    await montar(tester);
    final antes = m.servicios.cambios.value;
    await tocar(tester, 'match_si');
    expect(m.api.llamadas, containsAllInOrder(['ponerEnCola 1', 'pildora 1']));
    expect(find.byType(PildoraScreen), findsOneWidget);
    expect(m.servicios.cambios.value, antes + 1);

    Navigator.of(tester.element(find.byType(PildoraScreen))).pop();
    await asentar(tester);
    expect(_carta(2), findsOneWidget);
  });

  testWidgets('deslizar a la derecha también', (tester) async {
    m.api.pildorasDadas = {1: pildoraPrueba(id: 1)};
    await montar(tester);
    await tester.drag(_carta(1), const Offset(200, 0));
    await asentar(tester);
    expect(find.byType(PildoraScreen), findsOneWidget);
  });

  testWidgets('cerrada sin leerla, dice dónde espera y se puede deshacer', (
    tester,
  ) async {
    m.api.pildorasDadas = {1: pildoraPrueba(id: 1)};
    final t = await textos();
    await montar(tester);
    await corazonYCerrar(tester);
    expect(find.text(t.matchGuardada), findsOneWidget);

    await tocar(tester, 'match_deshacer');
    expect(
      m.api.llamadas,
      containsAllInOrder([
        'ponerEnCola 1',
        'quitarDeCola 1',
        'deshacerDescarte 1',
      ]),
    );
    expect(_carta(1), findsOneWidget);
    expect(find.text(t.matchGuardada), findsNothing);
    expect(_clave('match_deshacer'), findsNothing);
  });

  testWidgets('leída, ni espera ni se deshace', (tester) async {
    m.api.pildorasDadas = {1: pildoraPrueba(id: 1)};
    final t = await textos();
    await montar(tester);
    await tocar(tester, 'match_si');
    final siguiente = _clave('pildora_siguiente');
    for (var i = 0; i < 20 && siguiente.evaluate().isNotEmpty; i++) {
      await tocar(tester, 'pildora_siguiente');
    }
    await tocar(tester, 'pildora_terminar');
    expect(m.api.llamadas, contains('enviarLectura 1'));
    nordayNavigatorKey.currentState!.popUntil((r) => r.isFirst);
    await asentar(tester);
    expect(find.text(t.matchGuardada), findsNothing);
    expect(_clave('match_deshacer'), findsNothing);
    expect(_carta(2), findsOneWidget);
  });

  testWidgets('desde Match se entra por la portada', (tester) async {
    m.api.pildorasDadas = {1: pildoraPrueba(id: 1)};
    await montar(tester);
    await tocar(tester, 'match_si');
    expect(find.byType(PildoraScreen), findsOneWidget);
    expect(find.text('Empezar'), findsOneWidget);
    expect(_clave('pildora_progreso'), findsNothing);
  });

  group('si el servidor tarda', () {
    testWidgets('con algo guardado, a los 4 s se ofrece; lo que llegue sale '
        'solo', (tester) async {
      final t = await textos();
      m.disco.datos['u7_p5_v1.json'] = '{"id":5}';
      final espera = (m.api as _ApiLenta).espera = Completer<void>();
      await montar(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(find.text(t.matchLentoTitulo), findsOneWidget);
      expect(find.text(t.matchLentoTexto(1)), findsOneWidget);
      await tester.tap(_clave('estado_vacio_accion'));
      expect(m.servicios.pestanaPedida.value, PestanaConocimiento.biblioteca);

      espera.complete();
      await asentar(tester);
      expect(_carta(1), findsOneWidget);
    });

    testWidgets('sin nada guardado se sigue esperando', (tester) async {
      final espera = (m.api as _ApiLenta).espera = Completer<void>();
      await montar(tester);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      espera.complete();
      await asentar(tester);
    });
  });

  group('«¿Te acuerdas de esta idea?»', () {
    Future<void> leidaAyer() => m.servicios.copias.apuntarRecuerdo(
      pildoraPrueba(id: 5),
      m.ahora.subtract(const Duration(days: 1)),
    );

    testWidgets('delante de la primera carta; al ver la idea, «Me acordaba» la '
        'quita y no vuelve', (tester) async {
      final t = await textos();
      await leidaAyer();
      await montar(tester);
      expect(find.text(t.recuerdoTitulo), findsOneWidget);
      expect(find.text(resumenPrueba().gancho), findsOneWidget);
      expect(_carta(1), findsNothing);
      expect(find.text(t.recuerdoSi), findsNothing);

      await tocar(tester, 'recuerdo_ver');
      await tocar(tester, 'recuerdo_si');
      expect(_carta(1), findsOneWidget);
      expect(m.disco.datos, isNot(contains('u7_recuerdo.json')));
    });

    testWidgets('«Leerla otra vez» la abre; «Ahora no» sigue con Match', (
      tester,
    ) async {
      m.api.pildorasDadas = {5: pildoraPrueba(id: 5, leida: true)};
      await leidaAyer();
      await montar(tester);
      await tocar(tester, 'recuerdo_ver');
      await tocar(tester, 'recuerdo_releer');
      expect(m.api.llamadas, contains('pildora 5'));
      expect(find.byType(PildoraScreen), findsOneWidget);
    });

    testWidgets('«Ahora no» sigue con Match', (tester) async {
      await leidaAyer();
      await montar(tester);
      await tocar(tester, 'recuerdo_no');
      expect(_carta(1), findsOneWidget);
    });

    testWidgets('el mismo día no sale, ni con los retos encendidos', (
      tester,
    ) async {
      final t = await textos();
      await m.servicios.copias.apuntarRecuerdo(pildoraPrueba(id: 5), m.ahora);
      await montar(tester);
      expect(find.text(t.recuerdoTitulo), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await leidaAyer();
      m.servicios.retosActivos = true;
      await montar(tester);
      expect(find.text(t.recuerdoTitulo), findsNothing);
    });

    for (final identidad in catalogoIdentidades.keys) {
      testWidgets('a 320 en $identidad, con la letra al doble, sin desbordes', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: 2);
        await leidaAyer();
        await montar(tester);
        await tester.ensureVisible(_clave('recuerdo_ver'));
        await tocar(tester, 'recuerdo_ver');
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('el corazón sin guardar: al cerrarla vuelve la carta, se dice y '
      'se repite', (tester) async {
    final t = await textos();
    m.api.pildorasDadas = {1: pildoraPrueba(id: 1)};
    m.api.errores['ponerEnCola'] = sinRed;
    await montar(tester);
    await corazonYCerrar(tester);
    expect(_carta(1), findsOneWidget);
    expect(find.text(t.matchErrorCola), findsOneWidget);

    m.api.errores.clear();
    await corazonYCerrar(tester);
    expect(find.text(t.matchErrorCola), findsNothing);
    expect(_carta(2), findsOneWidget);
    expect(m.api.llamadas.where((l) => l == 'ponerEnCola 1'), hasLength(2));
  });

  testWidgets('decidida la última, aún se puede deshacer', (tester) async {
    m.api.tarjetasDadas = [tarjetaPrueba(1)];
    m.api.finDado = FinMatch.cerradas;
    await montar(tester);
    await tocar(tester, 'match_no');
    expect(_carta(1), findsNothing);
    await tocar(tester, 'match_deshacer');
    expect(_carta(1), findsOneWidget);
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

    m.api.pildorasDadas = {2: pildoraPrueba(id: 2)};
    await tocar(tester, 'match_no');
    await tocar(tester, 'match_si');
    nordayNavigatorKey.currentState!.pop();
    await asentar(tester);
    // Ahora es la del corazón la que se deshace.
    await tocar(tester, 'match_deshacer');
    expect(m.api.llamadas.last, 'deshacerDescarte 2');
  });

  testWidgets('un «Deshacer» no adelanta a su «No»', (tester) async {
    await montar(tester);
    await tester.tap(_clave('match_no'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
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
    m.api.pildorasDadas = {1: pildoraPrueba(id: 1)};
    await corazonYCerrar(tester);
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

  testWidgets('sin red y sin nada guardado, solo reintentar', (tester) async {
    m.api.errores['match'] = sinRed;
    await montar(tester);
    expect(_clave('match_error_otra'), findsNothing);
    m.api.errores.clear();
    await tester.tap(find.text('Reintentar'));
    await asentar(tester);
    expect(_carta(1), findsOneWidget);
  });

  testWidgets('con un fallo: reintentar, o la Biblioteca', (tester) async {
    m.api.errores['match'] = errorApi(MotivoError.otro);
    await montar(tester);
    await tester.tap(_clave('match_error_otra'));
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
          'match_si',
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
