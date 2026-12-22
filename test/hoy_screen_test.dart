import 'dart:async';

import 'package:conocimiento_app_mobile/models/hoy.dart';
import 'package:conocimiento_app_mobile/models/pestana.dart';
import 'package:conocimiento_app_mobile/screens/bandeja_screen.dart';
import 'package:conocimiento_app_mobile/screens/hoy_screen.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/screens/ruta_screen.dart';
import 'package:conocimiento_app_mobile/services/servicios_conocimiento.dart';
import 'package:conocimiento_app_mobile/theme/icono_rama.dart';
import 'package:conocimiento_app_mobile/widgets/brinco.dart';
import 'package:conocimiento_app_mobile/widgets/dibujo_portada.dart';
import 'package:conocimiento_app_mobile/widgets/error_carga.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

const _ruta = RutaEnCurso(
  id: 4,
  titulo: 'Cómo funciona lo cotidiano',
  hechas: 2,
  total: 6,
);

Finder _clave(String c) => find.byKey(ValueKey(c));

/// Una pantalla alta: todo cabe sin hacer scroll.
Future<Montaje> _abrir(
  WidgetTester tester,
  Hoy hoy, {
  bool activa = true,
  Montaje? montaje,
}) async {
  pantalla(tester, tamano: const Size(400, 2400));
  final m = montaje ?? Montaje();
  m.api.hoyDado = hoy;
  await tester.pumpWidget(m.pestana(HoyScreen(activa: activa)));
  await asentar(tester);
  return m;
}

Hoy _hoy({
  MotivoHoy? motivo = MotivoHoy.ruta,
  bool conPildora = true,
  String? titulo,
  int pendientes = 0,
  int faltan = 0,
  String? portadaSvg,
  int dias = 0,
  bool hoyCuenta = false,
  int protectores = 0,
  bool protegidaAyer = false,
  RutaEnCurso? ruta,
  int hechasHoy = 0,
}) => hoyPrueba(
  siguiente: conPildora ? resumenPrueba(titulo: titulo) : null,
  motivo: conPildora ? motivo : null,
  pendientes: pendientes,
  faltan: faltan,
  portadaSvg: portadaSvg,
  dias: dias,
  hoyCuenta: hoyCuenta,
  protectores: protectores,
  protegidaAyer: protegidaAyer,
  rutaEnCurso: ruta,
  hechasHoy: hechasHoy,
);

/// Una API cuyo `hoy()` espera a que el test complete cada petición.
class _ApiManual extends ApiFalsa {
  final List<Completer<Hoy>> pedidos = [];

  @override
  Future<Hoy> hoy() {
    llamadas.add('hoy');
    final c = Completer<Hoy>();
    pedidos.add(c);
    return c.future;
  }
}

Montaje _montajeCon(ApiFalsa api) {
  final m = Montaje();
  m.servicios = ServiciosConocimiento(
    api: api,
    colaLecturas: m.cola,
    usuarioActual: () async => m.usuario,
    cargarMascota: (_) async {},
    recargarIdentidad: (_) async {},
    precargarCuarto: (_, _) async {},
    celebrar: (_) async {},
    compartir: (_) async {},
    preguntarComoNosConociste: (_) async {},
    ofrecerIdentidad: (_, _) async {},
    ahora: () => m.ahora,
  );
  return m;
}

void _volverAPrimerPlano(WidgetTester tester) {
  for (final e in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(e);
  }
}

int _pedidas(Montaje m) => m.api.llamadas.where((l) => l == 'hoy').length;

void main() {
  // El cuarto de Nori, del core, pide a la red: un cliente que da 404, puesto
  // antes de que nadie use `ApiServiceCore.cliente`.
  http.runWithClient(
    () => ApiServiceCore.cliente,
    () => MockClient((_) async => http.Response('{}', 404)),
  );

  testWidgets('tocar a Nori pide su pestaña', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final m = await _abrir(tester, _hoy());
    final t = await textos();

    final nori = find.byType(MascotaAnimadaViva);
    expect(tester.getSize(nori).shortestSide, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(_clave('nori_tocable')),
      matchesSemantics(label: t.perfilNori, isButton: true, hasTapAction: true),
    );

    await tester.tap(nori);
    await asentar(tester);
    expect(m.servicios.pestanaPedida.value, PestanaConocimiento.nori);
  });

  testWidgets('con ruta, retos, racha y ruta en curso lo enseña todo con una '
      'sola llamada', (tester) async {
    final m = await _abrir(tester, _hoy(pendientes: 3, dias: 4, ruta: _ruta));
    final t = await textos();

    expect(find.text('Por qué bostezan las farolas'), findsOneWidget);
    expect(
      find.text('Una pregunta absurda con una respuesta que no lo es.'),
      findsOneWidget,
    );
    expect(find.text(t.hoyBandeja(3)), findsOneWidget);
    expect(find.text(t.hoyRacha(4)), findsOneWidget);
    expect(find.text(t.hoyRachaFalta), findsOneWidget);
    expect(find.text('Cómo funciona lo cotidiano'), findsOneWidget);
    expect(find.text(t.hoyRutaProgreso(2, 6)), findsOneWidget);
    expect(_pedidas(m), 1);
    expect(tester.takeException(), isNull);
  });

  group('el motivo', () {
    for (final (motivo, texto) in [
      (MotivoHoy.faltaReto, (l) => l.hoyMotivoReto),
      (MotivoHoy.ruta, (l) => l.hoyMotivoRuta),
      (MotivoHoy.cola, (l) => l.hoyMotivoCola),
      (MotivoHoy.nueva, (l) => l.hoyMotivoNueva),
      (null, (l) => l.hoyMotivoNueva),
    ]) {
      testWidgets('$motivo pone su antetítulo', (tester) async {
        await _abrir(tester, _hoy(motivo: motivo));
        final t = await textos();
        expect(find.text(texto(t) as String), findsOneWidget);
      });
    }

    testWidgets('faltaReto: botón de contestar y el título en vez del gancho', (
      tester,
    ) async {
      await _abrir(tester, _hoy(motivo: MotivoHoy.faltaReto));
      final t = await textos();
      expect(
        find.descendant(
          of: _clave('hoy_abrir'),
          matching: find.text(t.hoyContestar),
        ),
        findsOneWidget,
      );
      expect(
        find.text('Una pregunta absurda con una respuesta que no lo es.'),
        findsNothing,
      );
      expect(find.text('Por qué bostezan las farolas'), findsOneWidget);
    });
  });

  testWidgets('«Leer» abre la píldora con esa id', (tester) async {
    await _abrir(tester, _hoy());
    final t = await textos();
    expect(
      find.descendant(of: _clave('hoy_abrir'), matching: find.text(t.hoyLeer)),
      findsOneWidget,
    );
    await tester.tap(_clave('hoy_abrir'));
    await asentar(tester);
    expect(
      tester.widget<PildoraScreen>(find.byType(PildoraScreen)).pildoraId,
      3,
    );
  });

  testWidgets('«Responder» abre la bandeja', (tester) async {
    await _abrir(tester, _hoy(pendientes: 2));
    await tester.tap(_clave('hoy_responder'));
    await asentar(tester);
    expect(find.byType(BandejaScreen), findsOneWidget);
  });

  testWidgets('la tarjeta de la ruta abre su ruta', (tester) async {
    final m = await _abrir(tester, _hoy(ruta: _ruta));
    await tester.tap(_clave('hoy_ruta'));
    await asentar(tester);
    expect(find.byType(RutaScreen), findsOneWidget);
    expect(m.api.llamadas, contains('ruta 4'));
    expect(m.servicios.pestanaPedida.value, isNull);
  });

  testWidgets('«Ir a Explorar» pide la pestaña Explorar', (tester) async {
    final m = await _abrir(tester, _hoy(conPildora: false));
    await tester.tap(_clave('hoy_explorar'));
    await tester.pump();
    expect(m.servicios.pestanaPedida.value, PestanaConocimiento.explorar);
  });

  group('el freno', () {
    testWidgets('con faltan > 0 la bandeja va encima de la píldora', (
      tester,
    ) async {
      await _abrir(tester, _hoy(pendientes: 5, faltan: 3));
      final t = await textos();
      expect(find.text(t.hoySaludoFreno), findsOneWidget);
      expect(find.text(t.frenoTexto(3)), findsOneWidget);
      expect(
        tester.getTopLeft(_clave('hoy_bandeja')).dy,
        lessThan(tester.getTopLeft(_clave('hoy_pildora')).dy),
      );
    });

    testWidgets('con 8 pendientes y faltan 0, debajo y sin ese texto', (
      tester,
    ) async {
      await _abrir(tester, _hoy(pendientes: 8, faltan: 0));
      final t = await textos();
      expect(find.text(t.hoySaludoFreno), findsNothing);
      expect(find.text(t.frenoTexto(0)), findsNothing);
      expect(find.text(t.hoySaludoRetos), findsOneWidget);
      expect(
        tester.getTopLeft(_clave('hoy_bandeja')).dy,
        greaterThan(tester.getTopLeft(_clave('hoy_pildora')).dy),
      );
    });
  });

  group('la portada', () {
    testWidgets('con svg sale el dibujo', (tester) async {
      await _abrir(tester, _hoy(portadaSvg: svgPrueba));
      expect(find.byType(DibujoPortada), findsOneWidget);
    });

    testWidgets('sin svg y con uno roto, la píldora se ve igual', (
      tester,
    ) async {
      await _abrir(tester, _hoy());
      // Sin dibujo, el icono de su rama sobre el disco.
      expect(find.byType(DibujoPortada), findsOneWidget);
      expect(find.byIcon(iconoDeRama('mente')), findsOneWidget);
      expect(find.text('Por qué bostezan las farolas'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await _abrir(tester, _hoy(portadaSvg: 'esto no es un svg'));
      expect(find.text('Por qué bostezan las farolas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tocar el cartel abre la píldora', (tester) async {
      await _abrir(tester, _hoy());
      await tester.tap(find.text('Por qué bostezan las farolas'));
      await asentar(tester);
      expect(find.byType(PildoraScreen), findsOneWidget);
    });
  });

  group('la racha', () {
    testWidgets('protectores: 2 los cuenta; con 0 no hay nada', (tester) async {
      await _abrir(tester, _hoy(protectores: 2));
      final t = await textos();
      expect(find.text(t.hoyProtectores(2)), findsOneWidget);
      expect(find.text('2 protectores guardados'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await _abrir(tester, _hoy());
      expect(_clave('hoy_protectores'), findsNothing);
    });

    testWidgets('protegidaAyer solo saluda si hoy no hay nada hecho', (
      tester,
    ) async {
      await _abrir(tester, _hoy(protegidaAyer: true));
      final t = await textos();
      expect(find.text(t.hoySaludoProtegida), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await _abrir(tester, _hoy(protegidaAyer: true, hechasHoy: 1));
      expect(find.text(t.hoySaludoProtegida), findsNothing);
      expect(find.text(t.hoySaludoHechas(1)), findsOneWidget);
    });

    testWidgets('hoy cuenta y racha por estrenar', (tester) async {
      await _abrir(tester, _hoy(dias: 2, hoyCuenta: true));
      final t = await textos();
      expect(find.text(t.hoyRachaCuenta), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await _abrir(tester, _hoy());
      expect(find.text(t.hoyRacha(0)), findsOneWidget);
      expect(find.text(t.hoyRachaCero), findsOneWidget);
    });
  });

  group('el brinco de la llama', () {
    final llama = find.descendant(
      of: find.descendant(
        of: _clave('hoy_racha'),
        matching: find.byType(Brinco),
      ),
      matching: find.byType(ScaleTransition),
    );
    double escala(WidgetTester tester) =>
        tester.widget<ScaleTransition>(llama).scale.value;

    /// Cambia lo que dará el servidor, avisa y mide cuánto llega a crecer.
    Future<double> recargarCon(WidgetTester tester, Montaje m, Hoy hoy) async {
      m.api.hoyDado = hoy;
      m.servicios.avisarCambio();
      await tester.pump();
      var maximo = 1.0;
      for (var i = 0; i < 24; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        if (escala(tester) > maximo) maximo = escala(tester);
      }
      return maximo;
    }

    testWidgets('de 4 a 5 días, la llama salta', (tester) async {
      final m = await _abrir(tester, _hoy(dias: 4));
      expect(await recargarCon(tester, m, _hoy(dias: 5)), greaterThan(1.1));
    });

    testWidgets('de 4 a 4 y de 5 a 0, no', (tester) async {
      final m = await _abrir(tester, _hoy(dias: 4));
      expect(await recargarCon(tester, m, _hoy(dias: 4)), 1);
      expect(await recargarCon(tester, m, _hoy(dias: 0)), 1);
    });

    testWidgets('al entrar, tampoco', (tester) async {
      await _abrir(tester, _hoy(dias: 4));
      await tester.pump(const Duration(milliseconds: 100));
      expect(escala(tester), 1);
    });
  });

  testWidgets('sin siguiente, «Nada nuevo»; sin retos, bandeja vacía y sin '
      'botón', (tester) async {
    await _abrir(tester, _hoy(conPildora: false));
    final t = await textos();
    expect(find.text(t.hoyNadaTitulo), findsOneWidget);
    expect(find.text(t.hoySaludoNada), findsOneWidget);
    expect(find.text(t.hoyBandejaVacia), findsOneWidget);
    expect(_clave('hoy_responder'), findsNothing);
  });

  group('la recarga', () {
    testWidgets('avisarCambio pide otra vez, sin rueda y dejando lo de antes', (
      tester,
    ) async {
      final api = _ApiManual();
      final m = _montajeCon(api);
      pantalla(tester, tamano: const Size(400, 2400));
      await tester.pumpWidget(m.pestana(const HoyScreen(activa: true)));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      api.pedidos[0].complete(_hoy(titulo: 'Antes'));
      await asentar(tester);
      expect(find.text('Antes'), findsOneWidget);

      m.servicios.avisarCambio();
      await tester.pump();
      expect(api.pedidos, hasLength(2));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Antes'), findsOneWidget);

      api.pedidos[1].complete(_hoy(titulo: 'Después'));
      await asentar(tester);
      expect(find.text('Después'), findsOneWidget);
      expect(find.text('Antes'), findsNothing);
    });

    testWidgets('si la recarga falla, se queda lo de antes sin aviso', (
      tester,
    ) async {
      final m = await _abrir(tester, _hoy(titulo: 'Antes'));
      m.api.errores['hoy'] = sinRed;
      m.servicios.avisarCambio();
      await asentar(tester);
      expect(_pedidas(m), 2);
      expect(find.text('Antes'), findsOneWidget);
      expect(find.byType(ErrorCarga), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('con activa false no pide; al pasar a true, sí', (
      tester,
    ) async {
      final m = await _abrir(tester, _hoy(), activa: false);
      expect(_pedidas(m), 1);

      m.servicios.avisarCambio();
      await asentar(tester);
      expect(_pedidas(m), 1);

      await tester.pumpWidget(m.pestana(const HoyScreen(activa: true)));
      await asentar(tester);
      expect(_pedidas(m), 2);
    });

    testWidgets('al volver a primer plano pide otra vez', (tester) async {
      final m = await _abrir(tester, _hoy());
      _volverAPrimerPlano(tester);
      await asentar(tester);
      expect(_pedidas(m), 2);
    });

    testWidgets('una respuesta vieja no pisa la nueva', (tester) async {
      final api = _ApiManual();
      final m = _montajeCon(api);
      pantalla(tester, tamano: const Size(400, 2400));
      await tester.pumpWidget(m.pestana(const HoyScreen(activa: true)));
      await tester.pump();
      api.pedidos[0].complete(_hoy(titulo: 'Inicial'));
      await asentar(tester);

      m.servicios.avisarCambio();
      await tester.pump();
      m.servicios.avisarCambio();
      await tester.pump();
      expect(api.pedidos, hasLength(3));

      api.pedidos[2].complete(_hoy(titulo: 'Segunda'));
      await asentar(tester);
      api.pedidos[1].complete(_hoy(titulo: 'Primera'));
      await asentar(tester);
      expect(find.text('Segunda'), findsOneWidget);
      expect(find.text('Primera'), findsNothing);
    });

    testWidgets('tirar hacia abajo pide y, si falla, avisa', (tester) async {
      final m = await _abrir(tester, _hoy(titulo: 'Antes'));
      m.api.errores['hoy'] = sinRed;
      // El disparo es una fracción del alto: con la pantalla alta no llega.
      pantalla(tester, tamano: const Size(400, 600));
      await tester.pump();
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await asentar(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(_pedidas(m), 2);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Antes'), findsOneWidget);
    });
  });

  testWidgets('sin red de entrada sale el error y «Reintentar» lo arregla', (
    tester,
  ) async {
    final m = Montaje();
    m.api.errores['hoy'] = sinRed;
    await _abrir(tester, _hoy(titulo: 'Ya hay'), montaje: m);
    final t = await textos();
    expect(find.byType(ErrorCarga), findsOneWidget);

    m.api.errores.clear();
    await tester.tap(find.text(t.errorReintentar));
    await asentar(tester);
    expect(find.byType(ErrorCarga), findsNothing);
    expect(find.text('Ya hay'), findsOneWidget);
  });

  for (final identidad in identidadesPrueba) {
    for (final letra in [1.0, 2.0]) {
      testWidgets('completa en $identidad a 320 con letra ×$letra', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: letra);
        final m = Montaje();
        m.api.hoyDado = _hoy(
          pendientes: 5,
          faltan: 3,
          portadaSvg: svgPrueba,
          dias: 12,
          protectores: 2,
          ruta: _ruta,
          hechasHoy: 1,
        );
        await tester.pumpWidget(m.pestana(const HoyScreen(activa: true)));
        await asentar(tester);

        for (var i = 0; i < 12; i++) {
          await tester.drag(find.byType(ListView), const Offset(0, -300));
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
        expect(_clave('hoy_ruta'), findsOneWidget);
      });
    }
  }
}
