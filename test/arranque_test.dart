import 'dart:async';
import 'dart:convert';

import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/services/arranque.dart';
import 'package:conocimiento_app_mobile/widgets/portal_conocimiento.dart';
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

String _jwt() {
  final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 86400 * 30;
  final carga = base64Url.encode(utf8.encode(jsonEncode({'exp': exp})));
  return 'cabecera.$carga.firma';
}

Usuario _usuario() => Usuario(
  usuarioId: 9,
  nombre: 'Invitado',
  username: 'invitado',
  email: '',
  token: 'tok',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  http.runWithClient(
    () => ApiServiceCore.cliente,
    () => MockClient((_) async => http.Response('', 500)),
  );

  setUp(() {
    ApiServiceCore.appId = 'conocimiento';
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    Equipamiento.reiniciarParaTest();
    Equipamiento.obtenerInventario = (_) async => [];
    VersionMinimaService.leerVersionInstalada = () async => 10;
    VersionMinimaService.pedirVersionMinima = (_) async => 1;
    ArranqueInvitado.hayInvitadoGuardado = () async => false;
  });
  tearDown(() {
    ArranqueInvitado.restaurar();
    Equipamiento.reiniciarParaTest();
    VersionMinimaService.reiniciarParaTest();
  });

  Future<void> mostrar(WidgetTester tester, Sesion sesion) async {
    late BuildContext contexto;
    final m = Montaje();
    await tester.pumpWidget(
      m.app(
        Builder(
          builder: (c) {
            contexto = c;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      m.app(Builder(builder: (c) => destinoDe(c, sesion))),
    );
    expect(contexto, isNotNull);
    await tester.pump(const Duration(milliseconds: 100));
  }

  test('sin sesión ni invitado: nadie, y la bienvenida', () async {
    final sesion = await comprobarSesion();
    expect(sesion.usuarioId, isNull);
    expect(sesion.caducada, isFalse);
    expect(sesion.actualizar, isFalse);
  });

  testWidgets('sin sesión sale la bienvenida', (tester) async {
    pantalla(tester);
    await mostrar(tester, const Sesion());
    expect(find.byType(BienvenidaScreen), findsOneWidget);
  });

  test('con invitado guardado entra solo', () async {
    ArranqueInvitado.hayInvitadoGuardado = () async => true;
    ArranqueInvitado.entrar = () async =>
        (usuario: _usuario(), esNuevo: false, posee: true);
    final sesion = await comprobarSesion();
    expect(sesion.usuarioId, 9);
  });

  test('si entrar falla, sin sesión', () async {
    ArranqueInvitado.hayInvitadoGuardado = () async => true;
    ArranqueInvitado.entrar = () async => throw sinRed;
    expect((await comprobarSesion()).usuarioId, isNull);
  });

  testWidgets('un usuario sin identidad va al portal igual', (tester) async {
    pantalla(tester);
    await mostrar(tester, const Sesion(usuarioId: 9));
    expect(find.byType(PortalConocimiento), findsOneWidget);
    expect(find.byType(EleccionIdentidadScreen), findsNothing);
  });

  testWidgets('destinoTrasInvitado con posee: false va al portal', (
    tester,
  ) async {
    pantalla(tester);
    late BuildContext c;
    await tester.pumpWidget(
      Montaje().app(
        Builder(
          builder: (contexto) {
            c = contexto;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(destinoTrasInvitado(c, true, false, 9), isA<PortalConocimiento>());
    expect(find.byType(HomeShell), findsNothing);
  });

  testWidgets('sesión caducada: LoginScreen con el aviso', (tester) async {
    pantalla(tester);
    await mostrar(tester, const Sesion(caducada: true));
    final login = tester.widget<LoginScreen>(find.byType(LoginScreen));
    expect(login.sesionCaducada, isTrue);
  });

  test('versión por debajo de la mínima: actualizar', () async {
    SharedPreferences.setMockInitialValues({'version_minima_conocimiento': 99});
    VersionMinimaService.pedirVersionMinima = (_) async => 99;
    expect((await comprobarSesion()).actualizar, isTrue);
  });

  test('con sesión y la red parada no se espera a nada, y sale la identidad '
      'del móvil (P8, D-157)', () async {
    SharedPreferences.setMockInitialValues({
      'usuarioId': 5,
      'identidad_equipada_5': 'TEMA_DULCE',
    });
    FlutterSecureStorage.setMockInitialValues({'token': _jwt()});
    VersionMinimaService.pedirVersionMinima = (_) => Completer<int>().future;
    Equipamiento.obtenerInventario = (_) => Completer<List<dynamic>>().future;
    addTearDown(() => aplicarIdentidadEquipada(null));

    final sesion = await comprobarSesion().timeout(const Duration(seconds: 1));
    expect(sesion.usuarioId, 5);
    await pumpEventQueue();
    expect(identidadEquipadaNotifier.value.codigo, 'TEMA_DULCE');
  });

  test(
    'token en el almacén seguro y solo usuarioId en prefs: hay sesión',
    () async {
      SharedPreferences.setMockInitialValues({'usuarioId': 5});
      FlutterSecureStorage.setMockInitialValues({'token': _jwt()});
      final sesion = await comprobarSesion();
      expect(sesion.usuarioId, 5);
      expect(sesion.caducada, isFalse);
    },
  );
}
