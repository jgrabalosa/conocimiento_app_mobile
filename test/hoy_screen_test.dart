import 'dart:async';

import 'package:conocimiento_app_mobile/models/hoy.dart';
import 'package:conocimiento_app_mobile/models/pestana.dart';
import 'package:conocimiento_app_mobile/screens/bandeja_screen.dart';
import 'package:conocimiento_app_mobile/screens/hoy_screen.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/estado_nori.dart';
import 'package:conocimiento_app_mobile/services/servicios_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/usuario_actual.dart';
import 'package:conocimiento_app_mobile/theme/icono_rama.dart';
import 'package:conocimiento_app_mobile/widgets/brinco.dart';
import 'package:conocimiento_app_mobile/widgets/dibujo_portada.dart';
import 'package:conocimiento_app_mobile/widgets/error_carga.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

const _ruta = RutaEnCurso(
  id: 4,
  titulo: 'Cómo funciona lo cotidiano',
  hechas: 5,
  total: 12,
);

const _primero = PrimerReto(
  pildoraId: 7,
  titulo: 'Por qué se achican los jerséis',
  leidaEl: '2026-12-21',
  rama: ramaPrueba,
);

const _titulo = 'Por qué bostezan las farolas';
const _gancho = 'Una pregunta absurda con una respuesta que no lo es.';

Finder _clave(String c) => find.byKey(ValueKey(c));

/// Un `0` suelto en pantalla: un contador a cero.
Finder get _ceros => find.byWidgetPredicate(
  (w) => w is Text && RegExp(r'(^|\D)0(\D|$)').hasMatch(w.data ?? ''),
);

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
  MotivoHoy? motivo = MotivoHoy.cola,
  bool conPildora = true,
  String? titulo,
  int pendientes = 0,
  int faltan = 0,
  String? portadaSvg,
  int dias = 1,
  bool hoyCuenta = false,
  int protectores = 0,
  bool protegidaAyer = false,
  RutaEnCurso? ruta,
  int hechasHoy = 0,
  PrimerReto? primero,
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
  primero: primero,
);

/// El primer día: sin racha, sin nada hecho y una píldora nueva.
Hoy _dia1() => _hoy(motivo: MotivoHoy.nueva, dias: 0);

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
    copias: m.servicios.copias,
    usuarioActual: () async => m.usuario,
    cargarMascota: (_) async {},
    recargarIdentidad: (_) async {},
    precargarCuarto: (_, _) async {},
    celebrar: (_) async {},
    compartir: (_) async {},
    preguntarComoNosConociste: (_) async {},
    ofrecerIdentidad: (_, _) async {},
    permisoAvisos: () async => true,
    pedirAvisos: (_) async => true,
    encuestaPendiente: () async => false,
    identidadPendiente: (_) async => false,
    guardarNori: (_, {required origen}) async => null,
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

  setUp(() => estadoNoriNotifier.value = null);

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

  group('el primer día', () {
    testWidgets('Nori, la píldora y «Empezar»; nada más, ni un cero', (
      tester,
    ) async {
      await _abrir(tester, _dia1());
      final t = await textos();

      expect(find.text(t.navHoy), findsOneWidget);
      expect(find.text(t.hoySaludoPrimero), findsOneWidget);
      expect(find.byType(MascotaAnimadaViva), findsOneWidget);
      expect(_clave('hoy_pildora'), findsOneWidget);
      expect(
        find.descendant(
          of: _clave('hoy_abrir'),
          matching: find.text(t.hoyEmpezar),
        ),
        findsOneWidget,
      );
      expect(_clave('hoy_racha'), findsNothing);
      expect(_clave('hoy_bandeja'), findsNothing);
      expect(_clave('hoy_despues'), findsNothing);
      expect(_ceros, findsNothing);
      expect(find.byType(ElevatedButton), findsOneWidget);
    });

    testWidgets('con racha o con algo hecho, ya no es «Empezar»', (
      tester,
    ) async {
      await _abrir(
        tester,
        _hoy(motivo: MotivoHoy.nueva, dias: 0, hechasHoy: 1),
      );
      final t = await textos();
      expect(find.text(t.hoyEmpezar), findsNothing);
      expect(find.text(t.hoyLeer), findsOneWidget);
    });
  });

  group('con retos', () {
    testWidgets('uno solo: su título, «1 reto» y «Contestar» abre la bandeja', (
      tester,
    ) async {
      await _abrir(
        tester,
        _hoy(pendientes: 1, primero: _primero, portadaSvg: svgPrueba),
      );
      final t = await textos();

      expect(find.text(t.hoySaludoRetos), findsOneWidget);
      expect(find.text(t.hoyRetosDe), findsOneWidget);
      expect(find.text(t.hoyRetos(1)), findsOneWidget);
      expect(find.text('Por qué se achican los jerséis'), findsOneWidget);
      expect(find.text(t.hoyRetosNota), findsOneWidget);
      expect(_clave('hoy_pildora'), findsNothing);
      expect(find.byType(ElevatedButton), findsOneWidget);
      expect(
        find.descendant(
          of: _clave('hoy_responder'),
          matching: find.text(t.hoyContestarRetos),
        ),
        findsOneWidget,
      );

      await tester.tap(_clave('hoy_responder'));
      await asentar(tester);
      expect(find.byType(BandejaScreen), findsOneWidget);
    });

    testWidgets('con dibujo de su píldora a 104 en la tarjeta', (tester) async {
      await _abrir(tester, _hoy(pendientes: 1, primero: _primero));
      final dibujo = find.descendant(
        of: _clave('hoy_bandeja'),
        matching: find.byType(DibujoPortada),
      );
      expect(dibujo, findsOneWidget);
      expect(tester.getSize(dibujo).height, 104);
    });

    testWidgets('«Y después» abre la píldora siguiente', (tester) async {
      await _abrir(tester, _hoy(pendientes: 1, primero: _primero));
      final t = await textos();
      expect(
        find.descendant(
          of: _clave('hoy_despues'),
          matching: find.text(t.hoyDespues),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _clave('hoy_despues'),
          matching: find.text(_titulo),
        ),
        findsOneWidget,
      );
      expect(find.text('Mente · 2 min'), findsOneWidget);

      await tester.tap(find.text(_titulo));
      await asentar(tester);
      expect(
        tester.widget<PildoraScreen>(find.byType(PildoraScreen)).pildoraId,
        3,
      );
    });

    testWidgets('tres retos: sin el título de la píldora', (tester) async {
      await _abrir(tester, _hoy(pendientes: 3, primero: _primero));
      final t = await textos();
      expect(find.text(t.hoyRetos(3)), findsOneWidget);
      expect(find.text('Por qué se achican los jerséis'), findsNothing);
    });

    testWidgets('sin «primero» (servidor viejo): sale igual y sin dibujo', (
      tester,
    ) async {
      await _abrir(tester, _hoy(pendientes: 1));
      final t = await textos();
      expect(find.text(t.hoyRetos(1)), findsOneWidget);
      expect(find.text(t.hoyRetosNota), findsOneWidget);
      expect(
        find.descendant(
          of: _clave('hoy_bandeja'),
          matching: find.byType(DibujoPortada),
        ),
        findsNothing,
      );
      expect(_clave('hoy_responder'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin siguiente no hay «Y después»', (tester) async {
      await _abrir(tester, _hoy(pendientes: 2, conPildora: false));
      expect(_clave('hoy_despues'), findsNothing);
      expect(_clave('hoy_responder'), findsOneWidget);
    });
  });

  testWidgets('con freno: retos en grande, el texto del freno y sin fila', (
    tester,
  ) async {
    await _abrir(tester, _hoy(pendientes: 5, faltan: 3, primero: _primero));
    final t = await textos();
    expect(find.text(t.hoySaludoFreno), findsOneWidget);
    expect(find.text(t.hoyRetos(5)), findsOneWidget);
    expect(find.text(t.frenoTexto(3)), findsOneWidget);
    expect(_clave('hoy_despues'), findsNothing);
    expect(find.text(t.hoyDespues), findsNothing);
    expect(find.text(_titulo), findsNothing);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });

  group('retos al día', () {
    testWidgets('la píldora y «Leer» abre la píldora con esa id', (
      tester,
    ) async {
      await _abrir(tester, _hoy());
      final t = await textos();
      expect(find.text(_gancho), findsOneWidget);
      expect(_clave('hoy_bandeja'), findsNothing);
      expect(find.byType(ElevatedButton), findsOneWidget);
      expect(
        find.descendant(
          of: _clave('hoy_abrir'),
          matching: find.text(t.hoyLeer),
        ),
        findsOneWidget,
      );
      await tester.tap(_clave('hoy_abrir'));
      await asentar(tester);
      expect(
        tester.widget<PildoraScreen>(find.byType(PildoraScreen)).pildoraId,
        3,
      );
    });

    testWidgets('tocar el cartel también abre', (tester) async {
      await _abrir(tester, _hoy());
      await tester.tap(find.text(_gancho));
      await asentar(tester);
      expect(find.byType(PildoraScreen), findsOneWidget);
    });

    testWidgets(
      'faltaReto: «Contestar el reto» y el título en vez del gancho',
      (tester) async {
        await _abrir(tester, _hoy(motivo: MotivoHoy.faltaReto));
        final t = await textos();
        expect(find.text(t.hoySaludoReto), findsOneWidget);
        expect(
          find.descendant(
            of: _clave('hoy_abrir'),
            matching: find.text(t.hoyContestar),
          ),
          findsOneWidget,
        );
        expect(find.text(_gancho), findsNothing);
        expect(find.text(_titulo), findsOneWidget);
      },
    );

    testWidgets('de la ruta: su avance dentro del cartel', (tester) async {
      await _abrir(tester, _hoy(motivo: MotivoHoy.ruta, ruta: _ruta));
      final t = await textos();
      expect(find.text(t.hoySaludoRuta), findsOneWidget);
      final pie = _clave('hoy_ruta');
      expect(pie, findsOneWidget);
      expect(
        find.descendant(of: pie, matching: find.text(_ruta.titulo)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: pie, matching: find.text(t.hoyRutaProgreso(5, 12))),
        findsOneWidget,
      );
      // Dentro del cartel: encima del botón.
      expect(
        tester.getBottomLeft(pie).dy,
        lessThan(tester.getTopLeft(_clave('hoy_abrir')).dy),
      );
      expect(find.byType(ElevatedButton), findsOneWidget);
    });

    testWidgets('con motivo «cola», aunque haya ruta en curso, no', (
      tester,
    ) async {
      await _abrir(tester, _hoy(motivo: MotivoHoy.cola, ruta: _ruta));
      expect(_clave('hoy_ruta'), findsNothing);
      expect(find.text(_ruta.titulo), findsNothing);
    });

    testWidgets('de la ruta pero de otra ruta, tampoco', (tester) async {
      await _abrir(
        tester,
        _hoy(
          motivo: MotivoHoy.ruta,
          ruta: const RutaEnCurso(id: 99, titulo: 'Otra', hechas: 1, total: 2),
        ),
      );
      expect(_clave('hoy_ruta'), findsNothing);
    });

    testWidgets('«Ir a Explorar» pide la pestaña Explorar', (tester) async {
      final m = await _abrir(tester, _hoy(conPildora: false));
      final t = await textos();
      expect(find.text(t.hoyNadaTitulo), findsOneWidget);
      expect(find.text(t.hoySaludoNada), findsOneWidget);
      expect(_clave('hoy_responder'), findsNothing);
      await tester.tap(_clave('hoy_explorar'));
      await tester.pump();
      expect(m.servicios.pestanaPedida.value, PestanaConocimiento.match);
    });
  });

  group('el saludo', () {
    testWidgets('protegida ayer, solo si hoy no hay nada hecho', (
      tester,
    ) async {
      await _abrir(tester, _hoy(protegidaAyer: true, pendientes: 2));
      final t = await textos();
      expect(find.text(t.hoySaludoProtegida), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await _abrir(tester, _hoy(protegidaAyer: true, hechasHoy: 1));
      expect(find.text(t.hoySaludoProtegida), findsNothing);
      expect(find.text(t.hoySaludoHechas(1)), findsOneWidget);
    });

    testWidgets('hechas hoy, y luego la siguiente de la ruta', (tester) async {
      await _abrir(tester, _hoy(motivo: MotivoHoy.ruta, ruta: _ruta));
      final t = await textos();
      expect(find.text(t.hoySaludoRuta), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await _abrir(tester, _hoy());
      expect(find.text(t.hoySaludo), findsOneWidget);
    });
  });

  group('la racha', () {
    testWidgets('con 0 días no sale', (tester) async {
      await _abrir(tester, _hoy(dias: 0));
      expect(_clave('hoy_racha'), findsNothing);
      expect(find.byIcon(LucideIcons.flame), findsNothing);
    });

    testWidgets('con 6 y un protector: llama, «6 días» y escudo; la hoja '
        'lo cuenta', (tester) async {
      await _abrir(tester, _hoy(dias: 6, protectores: 1));
      final t = await textos();
      final racha = _clave('hoy_racha');
      expect(
        find.descendant(of: racha, matching: find.text(t.hoyRachaCorta(6))),
        findsOneWidget,
      );
      expect(
        find.descendant(of: racha, matching: find.byIcon(LucideIcons.flame)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: racha, matching: find.byIcon(LucideIcons.shield)),
        findsOneWidget,
      );
      expect(tester.getSize(racha).height, greaterThanOrEqualTo(48));
      expect(
        tester.getSemantics(racha),
        matchesSemantics(
          label: '${t.hoyRacha(6)}. ${t.hoyProtectores(1)}',
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(find.text(t.hoyRachaFalta), findsNothing);

      await tester.tap(racha);
      await asentar(tester);
      expect(find.text(t.hoyRacha(6)), findsOneWidget);
      expect(find.text(t.hoyRachaFalta), findsOneWidget);
      expect(find.text(t.hoyProtectores(1)), findsOneWidget);
    });

    testWidgets('sin protectores no hay escudo ni línea; si hoy cuenta, lo '
        'dice', (tester) async {
      await _abrir(tester, _hoy(dias: 2, hoyCuenta: true));
      final t = await textos();
      expect(find.byIcon(LucideIcons.shield), findsNothing);
      await tester.tap(_clave('hoy_racha'));
      await asentar(tester);
      expect(find.text(t.hoyRachaCuenta), findsOneWidget);
      expect(_clave('hoy_protectores'), findsNothing);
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

    testWidgets('de 4 a 4, no; y de 4 a 0 la llama se va', (tester) async {
      final m = await _abrir(tester, _hoy(dias: 4));
      expect(await recargarCon(tester, m, _hoy(dias: 4)), 1);
      m.api.hoyDado = _hoy(dias: 0);
      m.servicios.avisarCambio();
      await asentar(tester);
      expect(_clave('hoy_racha'), findsNothing);
    });

    testWidgets('al entrar, tampoco', (tester) async {
      await _abrir(tester, _hoy(dias: 4));
      await tester.pump(const Duration(milliseconds: 100));
      expect(escala(tester), 1);
    });
  });

  group('la cara de Nori', () {
    MascotaAnimadaViva nori(WidgetTester tester) =>
        tester.widget<MascotaAnimadaViva>(find.byType(MascotaAnimadaViva));

    testWidgets('sin nada del servidor, feliz', (tester) async {
      await _abrir(tester, _hoy());
      expect(nori(tester).estado, 'feliz');
    });

    testWidgets('la del servidor, si aún no ha hecho nada hoy', (tester) async {
      estadoNoriNotifier.value = 'triste';
      await _abrir(tester, _hoy());
      expect(nori(tester).estado, 'triste');
    });

    testWidgets('con algo hecho hoy, exultante', (tester) async {
      estadoNoriNotifier.value = 'triste';
      await _abrir(tester, _hoy(hechasHoy: 1));
      expect(nori(tester).estado, 'exultante');
    });

    testWidgets('si cambia mientras está abierta, se repinta', (tester) async {
      await _abrir(tester, _hoy());
      estadoNoriNotifier.value = 'dormida';
      await tester.pump();
      expect(nori(tester).estado, 'dormida');
    });

    test('un valor que el core no entiende cae en feliz, no en triste', () {
      expect(caraDeNori('triste'), 'triste');
      expect(caraDeNori('exultante'), 'exultante');
      expect(caraDeNori('hambrienta'), isNull);
      expect(caraDeNori(null), isNull);
      expect(caraDeNori(3), isNull);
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
      expect(find.text(_gancho), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await _abrir(tester, _hoy(portadaSvg: 'esto no es un svg'));
      expect(find.text(_gancho), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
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

    testWidgets('al contestar el último reto, la píldora sube a su sitio', (
      tester,
    ) async {
      final m = await _abrir(tester, _hoy(pendientes: 1, primero: _primero));
      final t = await textos();
      expect(_clave('hoy_bandeja'), findsOneWidget);
      expect(_clave('hoy_despues'), findsOneWidget);
      expect(_clave('hoy_abrir'), findsNothing);

      m.api.hoyDado = _hoy();
      m.servicios.avisarCambio();
      await asentar(tester);

      expect(_clave('hoy_bandeja'), findsNothing);
      expect(_clave('hoy_despues'), findsNothing);
      expect(_clave('hoy_pildora'), findsOneWidget);
      expect(find.text(_gancho), findsOneWidget);
      expect(find.text(t.hoyLeer), findsOneWidget);
      expect(find.byType(ElevatedButton), findsOneWidget);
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

  group('a 390 × 844 con letra ×1, el botón se ve sin hacer scroll', () {
    final casos = <String, Hoy Function()>{
      'el primer día': _dia1,
      'un día con retos': () => _hoy(
        pendientes: 1,
        primero: _primero,
        portadaSvg: svgPrueba,
        dias: 6,
        protectores: 1,
      ),
      'retos al día, de la ruta': () => _hoy(
        motivo: MotivoHoy.ruta,
        ruta: _ruta,
        portadaSvg: svgPrueba,
        dias: 6,
        protectores: 1,
      ),
    };
    for (final MapEntry(key: nombre, value: hoy) in casos.entries) {
      testWidgets(nombre, (tester) async {
        pantalla(tester, tamano: const Size(390, 844));
        final m = Montaje();
        m.api.hoyDado = hoy();
        await tester.pumpWidget(m.pestana(const HoyScreen(activa: true)));
        await asentar(tester);

        final boton = find.byType(ElevatedButton);
        expect(boton, findsOneWidget);
        final caja = tester.getRect(boton);
        expect(caja.top, greaterThanOrEqualTo(0));
        expect(caja.bottom, lessThanOrEqualTo(844));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('sin desbordes a 320', () {
    final casos = <String, Hoy Function()>{
      'el primer día': () =>
          _hoy(motivo: MotivoHoy.nueva, dias: 0, portadaSvg: svgPrueba),
      'un día con retos': () => _hoy(
        pendientes: 5,
        primero: _primero,
        portadaSvg: svgPrueba,
        dias: 12,
        protectores: 2,
      ),
      'con freno': () => _hoy(
        pendientes: 5,
        faltan: 3,
        primero: _primero,
        portadaSvg: svgPrueba,
        dias: 12,
        protectores: 2,
        hechasHoy: 1,
      ),
      'retos al día, de la ruta': () => _hoy(
        motivo: MotivoHoy.ruta,
        ruta: _ruta,
        portadaSvg: svgPrueba,
        dias: 12,
        protectores: 2,
      ),
    };
    for (final identidad in identidadesPrueba) {
      for (final letra in [1.0, 2.0]) {
        for (final MapEntry(key: nombre, value: hoy) in casos.entries) {
          testWidgets('$nombre en $identidad con letra ×$letra', (
            tester,
          ) async {
            pantalla(tester, identidad: identidad, letra: letra);
            final m = Montaje();
            m.api.hoyDado = hoy();
            await tester.pumpWidget(m.pestana(const HoyScreen(activa: true)));
            await asentar(tester);

            for (var i = 0; i < 12; i++) {
              await tester.drag(find.byType(ListView), const Offset(0, -300));
              await tester.pump(const Duration(milliseconds: 100));
            }
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}
