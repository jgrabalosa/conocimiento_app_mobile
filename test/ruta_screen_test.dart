import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/ruta.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/screens/ruta_screen.dart';
import 'package:conocimiento_app_mobile/widgets/error_carga.dart';
import 'package:conocimiento_app_mobile/widgets/paso_ruta.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

Finder _clave(String c) => find.byKey(ValueKey(c));

Future<Montaje> _abrir(
  WidgetTester tester, {
  Montaje? montaje,
  Size tamano = const Size(400, 2400),
}) async {
  pantalla(tester, tamano: tamano);
  final m = montaje ?? Montaje();
  m.api.rutaDada ??= rutaDetallePrueba();
  await tester.pumpWidget(m.app(const RutaScreen(rutaId: 3)));
  await asentar(tester);
  return m;
}

PasoRuta _paso(WidgetTester tester, int pildoraId) => tester.widget<PasoRuta>(
  find.ancestor(
    of: _clave('pildora_$pildoraId'),
    matching: find.byType(PasoRuta),
  ),
);

void main() {
  testWidgets('un paso por píldora, relleno solo en las hechas', (
    tester,
  ) async {
    await _abrir(tester);
    // La bloqueada (21) del nivel cerrado no sale.
    expect(find.byType(PasoRuta), findsNWidgets(4));
    expect(
      [
        for (final id in [11, 12, 13, 22]) _paso(tester, id).hecho,
      ],
      [true, false, false, true],
    );
    // Las hechas llevan su check dentro del punto.
    expect(
      find.descendant(
        of: find.byType(PasoRuta),
        matching: find.byIcon(LucideIcons.check),
      ),
      findsNWidgets(2),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('paso_punto')).first).width,
      28,
    );
  });

  testWidgets('primero y último, en cada nivel', (tester) async {
    await _abrir(tester);
    expect(
      [
        for (final id in [11, 12, 13, 22]) _paso(tester, id).primero,
      ],
      [true, false, false, true],
    );
    expect(
      [
        for (final id in [11, 12, 13, 22]) _paso(tester, id).ultimo,
      ],
      [false, false, true, true],
    );
  });

  group('siguienteDe', () {
    NivelRuta nivel(int n, bool abierto, List<EstadoPildora> estados) =>
        NivelRuta(
          nivel: n,
          abierto: abierto,
          pildoras: [
            for (var i = 0; i < estados.length; i++)
              resumenPrueba(id: n * 10 + i, estado: estados[i]),
          ],
        );
    RutaDetalle de(List<NivelRuta> ns) =>
        RutaDetalle(ruta: rutaPrueba(), niveles: ns);

    test('falta el reto antes que una nueva', () {
      final r = de([
        nivel(1, true, [
          EstadoPildora.hecha,
          EstadoPildora.nueva,
          EstadoPildora.faltaReto,
        ]),
      ]);
      expect(siguienteDe(r)?.id, 12);
    });

    test('sin retos pendientes, la primera nueva o en cola', () {
      final r = de([
        nivel(1, true, [
          EstadoPildora.hecha,
          EstadoPildora.enCola,
          EstadoPildora.nueva,
        ]),
      ]);
      expect(siguienteDe(r)?.id, 11);
    });

    test('nunca una de un nivel cerrado', () {
      final r = de([
        nivel(1, true, [EstadoPildora.hecha]),
        nivel(2, false, [EstadoPildora.faltaReto, EstadoPildora.nueva]),
      ]);
      expect(siguienteDe(r), isNull);
    });

    test('el reto de un nivel abierto gana a una nueva de uno anterior', () {
      final r = de([
        nivel(1, true, [EstadoPildora.nueva]),
        nivel(2, true, [EstadoPildora.faltaReto]),
      ]);
      expect(siguienteDe(r)?.id, 20);
    });

    test('ruta completa: null', () {
      final r = de([
        nivel(1, true, [EstadoPildora.hecha, EstadoPildora.hecha]),
      ]);
      expect(siguienteDe(r), isNull);
    });
  });

  testWidgets('una sola destacada, con su botón, y abre la suya', (
    tester,
  ) async {
    await _abrir(tester);
    final t = await textos();
    expect(_clave('ruta_seguir'), findsOneWidget);
    // La destacada es la 12 (le falta el reto).
    expect(
      find.descendant(
        of: _clave('pildora_12'),
        matching: _clave('ruta_seguir'),
      ),
      findsOneWidget,
    );
    expect(find.text(t.hoyContestar), findsOneWidget);
    expect(find.byType(SuperficieIdentidad), findsOneWidget);

    await tester.tap(_clave('ruta_seguir'));
    await asentar(tester);
    expect(find.byType(PildoraScreen), findsOneWidget);
    expect(
      tester.widget<PildoraScreen>(find.byType(PildoraScreen)).pildoraId,
      12,
    );
  });

  testWidgets('la destacada nueva dice «Leer»', (tester) async {
    final m = Montaje();
    final base = rutaDetallePrueba();
    m.api.rutaDada = RutaDetalle(
      ruta: base.ruta,
      niveles: [
        NivelRuta(
          nivel: 1,
          abierto: true,
          total: 2,
          pildoras: [
            resumenPrueba(id: 11, titulo: 'Primera'),
            resumenPrueba(id: 12, titulo: 'Segunda'),
          ],
        ),
      ],
    );
    await _abrir(tester, montaje: m);
    final t = await textos();
    expect(find.text(t.hoyLeer), findsOneWidget);
    expect(
      find.descendant(
        of: _clave('pildora_11'),
        matching: _clave('ruta_seguir'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('ruta completa: sin destacada y la cabecera lo dice', (
    tester,
  ) async {
    final m = Montaje();
    m.api.rutaDada = RutaDetalle(
      ruta: rutaPrueba(hechas: 2, total: 2),
      niveles: [
        NivelRuta(
          nivel: 1,
          abierto: true,
          hechas: 2,
          total: 2,
          pildoras: [
            resumenPrueba(id: 11, estado: EstadoPildora.hecha),
            resumenPrueba(id: 12, estado: EstadoPildora.hecha),
          ],
        ),
      ],
    );
    await _abrir(tester, montaje: m);
    final t = await textos();
    expect(_clave('ruta_seguir'), findsNothing);
    expect(find.text(t.rutaCompleta), findsOneWidget);
  });

  testWidgets('el nivel cerrado no enseña la bloqueada y sí la leída', (
    tester,
  ) async {
    await _abrir(tester);
    final t = await textos();
    expect(find.text('Cuarta'), findsNothing);
    expect(_clave('pildora_21'), findsNothing);
    expect(_clave('pildora_22'), findsOneWidget);
    expect(find.text(t.rutaCerrado(1)), findsOneWidget);
    expect(find.byIcon(LucideIcons.lock), findsOneWidget);
    expect(find.text(t.hoyRutaProgreso(1, 2)), findsOneWidget);
  });

  testWidgets('la cabecera: en el color de la rama y sin AppBar', (
    tester,
  ) async {
    await _abrir(tester);
    expect(find.byType(AppBar), findsNothing);
    expect(_clave('ruta_cabecera'), findsOneWidget);
    expect(tester.getTopLeft(_clave('ruta_cabecera')).dy, 0);
    expect(tester.getSize(_clave('ruta_cabecera')).width, 400);
    await tester.tap(_clave('ruta_atras'));
    await asentar(tester);
  });

  testWidgets('al volver con otra hecha, la destacada cambia sin rueda', (
    tester,
  ) async {
    final m = await _abrir(tester);
    expect(
      find.descendant(
        of: _clave('pildora_12'),
        matching: _clave('ruta_seguir'),
      ),
      findsOneWidget,
    );
    final base = rutaDetallePrueba();
    final n = base.niveles[0];
    m.api.rutaDada = RutaDetalle(
      ruta: base.ruta,
      niveles: [
        NivelRuta(
          nivel: 1,
          abierto: true,
          hechas: 3,
          total: 3,
          pildoras: [
            n.pildoras[0],
            resumenPrueba(
              id: 12,
              titulo: 'Segunda',
              estado: EstadoPildora.hecha,
            ),
            n.pildoras[2],
          ],
        ),
        base.niveles[1],
      ],
    );
    m.servicios.avisarCambio();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await asentar(tester);
    expect(
      find.descendant(
        of: _clave('pildora_13'),
        matching: _clave('ruta_seguir'),
      ),
      findsOneWidget,
    );
    expect(_clave('ruta_seguir'), findsOneWidget);
  });

  testWidgets('el nivel cerrado dice cuántas faltan; el abierto, nada', (
    tester,
  ) async {
    await _abrir(tester);
    final t = await textos();
    expect(_clave('nivel_1'), findsOneWidget);
    expect(find.text(t.rutaNivel(1)), findsOneWidget);
    expect(find.text(t.rutaNivel(2)), findsOneWidget);
    expect(find.text(t.rutaCerrado(1)), findsOneWidget);
    expect(
      find.descendant(
        of: _clave('nivel_1'),
        matching: find.textContaining('para abrirlo'),
      ),
      findsNothing,
    );
  });

  testWidgets('una bloqueada en un nivel abierto avisa y no abre la píldora', (
    tester,
  ) async {
    // El nivel cerrado no las enseña; si llegara una en uno abierto, avisa.
    final m = Montaje();
    m.api.rutaDada = RutaDetalle(
      ruta: rutaPrueba(),
      niveles: [
        NivelRuta(
          nivel: 1,
          abierto: true,
          total: 2,
          pildoras: [
            resumenPrueba(id: 21, estado: EstadoPildora.bloqueada),
            resumenPrueba(id: 22),
          ],
        ),
      ],
    );
    await _abrir(tester, montaje: m);
    final t = await textos();
    await tester.tap(_clave('pildora_21'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PildoraScreen), findsNothing);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text(t.rutaCerradoSinCuenta),
      ),
      findsOneWidget,
    );
    // Varios toques no apilan avisos.
    await tester.tap(_clave('pildora_21'));
    await tester.pump();
    await tester.tap(_clave('pildora_21'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('la hecha de un nivel cerrado sí se abre', (tester) async {
    await _abrir(tester);
    await tester.tap(_clave('pildora_22'));
    await asentar(tester);
    expect(find.byType(PildoraScreen), findsOneWidget);
  });

  testWidgets('una nueva del nivel abierto se abre', (tester) async {
    await _abrir(tester);
    await tester.tap(_clave('pildora_13'));
    await asentar(tester);
    expect(find.byType(PildoraScreen), findsOneWidget);
  });

  testWidgets(
    'al cambiar y subir cambios, el nivel 2 aparece abierto sin rueda',
    (tester) async {
      final m = await _abrir(tester);
      final t = await textos();
      final base = rutaDetallePrueba();
      m.api.rutaDada = RutaDetalle(
        ruta: base.ruta,
        niveles: [
          base.niveles[0],
          NivelRuta(
            nivel: 2,
            abierto: true,
            hechas: 1,
            total: 2,
            pildoras: [
              resumenPrueba(id: 21, titulo: 'Cuarta', nivel: 2),
              base.niveles[1].pildoras[1],
            ],
          ),
        ],
      );
      m.servicios.avisarCambio();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await asentar(tester);
      expect(find.text(t.rutaCerrado(1)), findsNothing);
    },
  );

  group('completar un nivel', () {
    /// La ruta de prueba con el nivel 1 completo (3 de 3).
    RutaDetalle conNivel1Completo() {
      final base = rutaDetallePrueba();
      final n = base.niveles[0];
      return RutaDetalle(
        ruta: base.ruta,
        niveles: [
          NivelRuta(
            nivel: 1,
            abierto: true,
            hechas: 3,
            total: 3,
            pildoras: n.pildoras,
          ),
          base.niveles[1],
        ],
      );
    }

    Future<void> recargar(WidgetTester tester, Montaje m) async {
      m.servicios.avisarCambio();
      await tester.pump();
      await asentar(tester);
    }

    testWidgets('al entrar con un nivel ya completo, ninguna', (tester) async {
      final vibraciones = escucharVibracion(tester);
      final m = Montaje();
      m.api.rutaDada = conNivel1Completo();
      await _abrir(tester, montaje: m);
      expect(vibraciones, isEmpty);
    });

    testWidgets('al completarse a la vista, una heavyImpact; repetir no', (
      tester,
    ) async {
      final vibraciones = escucharVibracion(tester);
      final m = await _abrir(tester);
      expect(vibraciones, isEmpty);
      m.api.rutaDada = conNivel1Completo();
      await recargar(tester, m);
      expect(vibraciones, ['HapticFeedbackType.heavyImpact']);
      await recargar(tester, m);
      expect(vibraciones, hasLength(1));
    });

    testWidgets('con otra ruta encima espera hasta el pop', (tester) async {
      final vibraciones = escucharVibracion(tester);
      final m = await _abrir(tester);
      final navegador = tester.state<NavigatorState>(find.byType(Navigator));
      navegador.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('encima')),
        ),
      );
      await asentar(tester);
      m.api.rutaDada = conNivel1Completo();
      await recargar(tester, m);
      expect(vibraciones, isEmpty);
      navegador.pop();
      await asentar(tester);
      expect(vibraciones, ['HapticFeedbackType.heavyImpact']);
    });
  });

  testWidgets('404: la ruta ya no está y «Volver» cierra', (tester) async {
    pantalla(tester, tamano: const Size(400, 2400));
    final m = Montaje();
    await tester.pumpWidget(
      m.app(
        Builder(
          builder: (c) => TextButton(
            onPressed: () => abrirRuta(c, 3),
            child: const Text('ir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ir'));
    await asentar(tester);
    final t = await textos();
    expect(find.text(t.rutaNoEstaTitulo), findsOneWidget);
    await tester.tap(find.text(t.pildoraVolver));
    await asentar(tester);
    expect(find.byType(RutaScreen), findsNothing);
  });

  testWidgets('otro fallo: ErrorCarga', (tester) async {
    final m = Montaje();
    m.api.errores['ruta'] = sinRed;
    await _abrir(tester, montaje: m);
    expect(find.byType(ErrorCarga), findsOneWidget);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('recorrida entera: $identidad ×$letra a 320', (tester) async {
        pantalla(tester, identidad: identidad, letra: letra);
        final m = Montaje();
        m.api.rutaDada = rutaDetallePrueba();
        await tester.pumpWidget(m.app(const RutaScreen(rutaId: 3)));
        await asentar(tester);
        for (var i = 0; i < 10; i++) {
          await tester.drag(find.byType(ListView), const Offset(0, -300));
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
