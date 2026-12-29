import 'dart:async';

import 'package:conocimiento_app_mobile/models/aviso.dart';
import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/models/premio.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/entrada.dart';
import 'package:conocimiento_app_mobile/widgets/tarjeta_avisos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

Finder clave(String k) => find.byKey(ValueKey(k));

const _aceptada = LecturaAceptada(
  ResultadoLectura(premio: Premio(monedas: 5, xp: 1), diasRetos: [1, 7]),
  nueva: true,
);

String _dia(DateTime t) {
  final l = t.toLocal();
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${dos(l.month)}-${dos(l.day)}';
}

/// Un servidor que tarda [tarda] en decir la hora del aviso.
class _ApiConRed extends ApiFalsa {
  _ApiConRed(this.tarda);
  final Duration tarda;

  @override
  Future<AvisoDiario> aviso() async {
    await Future<void>.delayed(tarda);
    return super.aviso();
  }
}

/// El día del reloj de los tests.
final String _hoy = _dia(DateTime.utc(2026, 11, 18, 9));
const String _ayer = '2026-11-17';

Future<void> _tocar(WidgetTester tester, String k) async {
  await tester.ensureVisible(clave(k));
  await tester.tap(clave(k));
  await asentar(tester);
}

Future<Montaje> _abrir(
  WidgetTester tester, {
  void Function(Montaje m)? antes,
  ApiFalsa? api,
}) async {
  final m = Montaje(api: api);
  m.api.pildorasDadas = {
    3: pildoraPrueba(retoInmediato: retoPrueba(), visualSvg: svgPrueba),
  };
  m.api.envios.add(_aceptada);
  antes?.call(m);
  await tester.pumpWidget(m.app(const Scaffold()));
  await _abrirPildora(tester);
  return m;
}

/// La píldora encima de una pantalla base, para poder salir de ella.
Future<void> _abrirPildora(WidgetTester tester) async {
  unawaited(
    nordayNavigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const PildoraScreen(pildoraId: 3),
      ),
    ),
  );
  await asentar(tester);
}

/// Lee la píldora y contesta el reto hasta «Listo».
Future<void> _hastaElFin(WidgetTester tester) async {
  while (clave('pildora_siguiente').evaluate().isNotEmpty) {
    await tester.tap(clave('pildora_siguiente'));
    await asentar(tester);
  }
  await _tocar(tester, 'pildora_terminar');
  await _tocar(tester, 'reto_opcion_1');
  await _tocar(tester, 'reto_comprobar');
  await _tocar(tester, 'reto_continuar');
}

Future<bool> _preguntado() async =>
    (await SharedPreferences.getInstance()).getBool(
      '${claveAvisosPreguntado}7',
    ) ??
    false;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('el primer reto', () {
    testWidgets('el fin lleva la tarjeta, y al salir no hay más preguntas', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await _abrir(tester);
      await _hastaElFin(tester);
      expect(find.text('Hecha. Mañana te pregunto'), findsOneWidget);
      expect(find.text('¿Te aviso mañana?'), findsOneWidget);
      expect(
        find.text(
          'Un aviso al día como mucho, a las 20:00, y solo si ese día aún no '
          'has leído.',
        ),
        findsOneWidget,
      );
      expect(find.byType(LineaGanado), findsOneWidget);
      expect(clave('fin_biblioteca'), findsNothing);
      expect(clave('fin_otra'), findsNothing);
      // Se ven sin bajar.
      expect(tester.getRect(clave('avisos_si')).bottom, lessThan(844));
      expect(tester.getRect(clave('avisos_no')).bottom, lessThan(844));
      expect(tester.widget(clave('avisos_si')), isA<ElevatedButton>());
      expect(tester.widget(clave('avisos_no')), isA<TextButton>());
      // Aún no se ha pedido ni apuntado nada.
      expect(m.avisosPedidos, isEmpty);
      expect(await _preguntado(), isFalse);

      await _tocar(tester, 'avisos_si');
      expect(m.avisosPedidos, [7]);
      expect(find.byType(TarjetaAvisos), findsNothing);
      expect(find.text('Apuntado'), findsOneWidget);
      expect(
        find.text(
          'Si mañana a las 20:00 aún no has leído, te aviso. '
          'La hora se cambia en Menú › Ajustes.',
        ),
        findsOneWidget,
      );
      expect(find.text('Para que no se te olvide'), findsOneWidget);
      expect(clave('fin_otra'), findsOneWidget);
      expect(clave('fin_biblioteca'), findsOneWidget);
      expect(await _preguntado(), isTrue);

      await _tocar(tester, 'fin_otra');
      expect(m.identidadesOfrecidas, isEmpty);
      expect(m.preguntasComoNosConociste, 0);
    });

    testWidgets('con el aviso apagado, «Sí» lo enciende', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await _abrir(
        tester,
        antes: (m) =>
            m.api.avisoDado = const AvisoDiario(activo: false, hora: '08:30'),
      );
      await _hastaElFin(tester);
      await _tocar(tester, 'avisos_si');
      expect(m.api.avisosGuardados.single.activo, isTrue);
      expect(m.api.avisosGuardados.single.hora, '08:30');
      expect(find.textContaining('a las 08:30'), findsOneWidget);
    });

    testWidgets('denegado: el fin de siempre, sin reproches', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await _abrir(tester, antes: (m) => m.avisosConcedidos = false);
      await _hastaElFin(tester);
      await _tocar(tester, 'avisos_si');
      expect(m.avisosPedidos, [7]);
      expect(find.text('Hecha. Y no se te ha caído nada'), findsOneWidget);
      expect(find.text('Apuntado'), findsNothing);
      expect(find.byType(TarjetaAvisos), findsNothing);
      expect(clave('fin_biblioteca'), findsOneWidget);
      expect(m.api.avisosGuardados, isEmpty);
      expect(await _preguntado(), isTrue);
    });

    testWidgets('«Ahora no»: el fin de siempre, sin pedir el permiso', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await _abrir(tester);
      await _hastaElFin(tester);
      await _tocar(tester, 'avisos_no');
      expect(m.avisosPedidos, isEmpty);
      expect(find.text('Hecha. Y no se te ha caído nada'), findsOneWidget);
      expect(find.text('Para que no se te olvide'), findsOneWidget);
      expect(await _preguntado(), isTrue);
      await _tocar(tester, 'fin_biblioteca');
      expect(m.identidadesOfrecidas, isEmpty);
      expect(m.preguntasComoNosConociste, 0);
    });

    testWidgets('cerrar con la X sin contestar no cuenta como preguntado', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await _abrir(tester);
      await _hastaElFin(tester);
      await _tocar(tester, 'pildora_cerrar');
      expect(find.byType(PildoraScreen), findsNothing);
      expect(await _preguntado(), isFalse);
    });

    testWidgets('sin reto que vuelva mañana, el título de siempre', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await _abrir(
        tester,
        antes: (m) => m.api.envios
          ..clear()
          ..add(
            const LecturaAceptada(
              ResultadoLectura(diasRetos: [7]),
              nueva: true,
            ),
          ),
      );
      await _hastaElFin(tester);
      expect(find.byType(TarjetaAvisos), findsOneWidget);
      expect(find.text('Hecha. Y no se te ha caído nada'), findsOneWidget);
    });

    testWidgets('sin red para la hora, la tarjeta sale sin ella', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await _abrir(tester, antes: (m) => m.api.errores['aviso'] = sinRed);
      await _hastaElFin(tester);
      expect(
        find.text(
          'Un aviso al día como mucho, y solo si ese día aún no has leído.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('con la red lenta la tarjeta sale igual: la hora se pide al '
        'contestar, y si no ha llegado va sin ella', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      await _abrir(tester, api: _ApiConRed(const Duration(milliseconds: 700)));
      await _hastaElFin(tester);
      expect(find.byType(TarjetaAvisos), findsOneWidget);
      expect(find.textContaining('a las 20:00'), findsOneWidget);
    });

    testWidgets('con la red muy lenta, la tarjeta sale sin la hora', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await _abrir(tester, api: _ApiConRed(const Duration(seconds: 20)));
      await _hastaElFin(tester);
      expect(find.byType(TarjetaAvisos), findsOneWidget);
      expect(find.textContaining('a las'), findsNothing);
      await tester.pump(const Duration(seconds: 20));
    });

    testWidgets('sin red del todo, se sale igual', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await _abrir(
        tester,
        antes: (m) {
          m.permisoAvisos = true;
          m.api.errores['aviso'] = sinRed;
        },
      );
      await _hastaElFin(tester);
      expect(find.byType(TarjetaAvisos), findsNothing);
      await _tocar(tester, 'fin_biblioteca');
      expect(find.byType(PildoraScreen), findsNothing);
      expect(m.identidadesOfrecidas, isEmpty);
    });

    testWidgets('«Dejarlo para luego»: ni tarjeta ni preguntas', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await _abrir(tester);
      while (clave('pildora_siguiente').evaluate().isNotEmpty) {
        await tester.tap(clave('pildora_siguiente'));
        await asentar(tester);
      }
      await _tocar(tester, 'pildora_terminar');
      await _tocar(tester, 'reto_dejarlo');
      expect(find.byType(TarjetaAvisos), findsNothing);
      await _tocar(tester, 'fin_biblioteca');
      expect(m.identidadesOfrecidas, isEmpty);
      expect(m.preguntasComoNosConociste, 0);
    });
  });

  testWidgets('sin retos: la tarjeta sale tras la primera lectura', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 760));
    final m = await _abrir(
      tester,
      antes: (m) {
        m.api.pildorasDadas = {3: pildoraPrueba()};
        m.api.envios
          ..clear()
          ..add(
            const LecturaAceptada(
              ResultadoLectura(
                premio: Premio(monedas: 5, xp: 1),
                subtema: subtemaPrueba,
              ),
              nueva: true,
            ),
          );
      },
    );
    while (clave('pildora_siguiente').evaluate().isNotEmpty) {
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
    }
    await _tocar(tester, 'pildora_terminar');
    expect(find.byType(TarjetaAvisos), findsOneWidget);
    // Con la cuenta del subtema encima, se ven sin bajar.
    expect(find.text('Farolas 3/12'), findsOneWidget);
    expect(tester.getRect(clave('avisos_no')).bottom, lessThan(760));

    await _tocar(tester, 'avisos_si');
    expect(find.text('Apuntado'), findsOneWidget);
    await _tocar(tester, 'fin_otra');
    expect(m.identidadesOfrecidas, isEmpty);
    expect(find.byType(PildoraScreen), findsNothing);
  });

  group('otros días', () {
    testWidgets('la segunda píldora del mismo día: sin tarjeta y sin '
        'preguntas', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      SharedPreferences.setMockInitialValues({
        '${clavePrimeraLectura}7': _hoy,
        '${claveAvisosPreguntado}7': true,
      });
      final m = await _abrir(tester);
      await _hastaElFin(tester);
      expect(find.byType(TarjetaAvisos), findsNothing);
      expect(find.text('Hecha. Y no se te ha caído nada'), findsOneWidget);
      await _tocar(tester, 'fin_biblioteca');
      expect(m.identidadesOfrecidas, isEmpty);
      expect(m.preguntasComoNosConociste, 0);
    });

    testWidgets('otro día: la identidad en la primera salida y la encuesta '
        'en la siguiente', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      SharedPreferences.setMockInitialValues({
        '${clavePrimeraLectura}7': _ayer,
        '${claveAvisosPreguntado}7': true,
      });
      final m = await _abrir(tester);
      await _hastaElFin(tester);
      expect(find.byType(TarjetaAvisos), findsNothing);
      await _tocar(tester, 'fin_biblioteca');
      expect(m.identidadesOfrecidas, [7]);
      expect(m.preguntasComoNosConociste, 0);

      m.api.envios.add(_aceptada);
      await _abrirPildora(tester);
      await _hastaElFin(tester);
      await _tocar(tester, 'fin_biblioteca');
      expect(m.identidadesOfrecidas, [7]);
      expect(m.preguntasComoNosConociste, 1);
    });

    testWidgets('quien ya tenía la app: se le ofrece el aviso en el próximo '
        'fin, y solo esa vez', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      SharedPreferences.setMockInitialValues({
        '${clavePrimeraLectura}7': _ayer,
      });
      final m = await _abrir(tester);
      await _hastaElFin(tester);
      expect(find.byType(TarjetaAvisos), findsOneWidget);
      await _tocar(tester, 'avisos_no');
      await _tocar(tester, 'fin_biblioteca');
      // Esa salida no pregunta nada más: ya hubo tarjeta... y la siguiente
      // vez, ya no la hay.
      m.api.envios.add(_aceptada);
      await _abrirPildora(tester);
      await _hastaElFin(tester);
      expect(find.byType(TarjetaAvisos), findsNothing);
    });

    testWidgets('con el permiso ya dado, nunca la tarjeta', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await _abrir(tester, antes: (m) => m.permisoAvisos = true);
      await _hastaElFin(tester);
      expect(find.byType(TarjetaAvisos), findsNothing);
      expect(m.avisosPedidos, isEmpty);
    });
  });

  group('la tarjeta, sin desbordes', () {
    for (final identidad in identidadesPrueba) {
      for (final letra in [1.0, 2.0]) {
        testWidgets('$identidad, letra x${letra.toInt()} a 320', (
          tester,
        ) async {
          pantalla(tester, identidad: identidad, letra: letra);
          await _abrir(tester);
          await _hastaElFin(tester);
          expect(find.byType(TarjetaAvisos), findsOneWidget);
          await tester.ensureVisible(clave('avisos_no'));
          await asentar(tester);
          expect(tester.takeException(), isNull);
          await _tocar(tester, 'avisos_si');
          expect(tester.takeException(), isNull);
          expect(find.text('Apuntado'), findsOneWidget);
        });
      }
    }
  });
}
