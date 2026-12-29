import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/menu_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/arranque.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

/// Lo que pasa cuando la sesión se acaba sin que se pida: el servidor contesta
/// 401 (también con la cuenta borrada desde otra app de Norday), o la cuenta se
/// borra desde aquí.
void main() {
  // El Perfil del core pide a la red: un cliente que da 404.
  http.runWithClient(
    () => ApiServiceCore.cliente,
    () => MockClient((_) async => http.Response('{}', 404)),
  );

  late Montaje m;
  late Map<String, String> seguro;

  setUp(() {
    SharedPreferences.setMockInitialValues({'usuarioId': 7, 'nombre': 'Ana'});
    m = Montaje();
    seguro = {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (l) async {
            final args = l.arguments as Map<Object?, Object?>;
            final clave = '${args['key']}';
            switch (l.method) {
              case 'write':
                seguro[clave] = '${args['value']}';
              case 'read':
                return seguro[clave];
              case 'delete':
                seguro.remove(clave);
            }
            return null;
          },
        );
  });
  tearDown(() => ApiServiceCore.alCaducarSesion = null);

  testWidgets('un 401 del servidor lleva al login con el aviso, cierra lo que '
      'hubiera encima y no deja copias en el móvil', (tester) async {
    pantalla(tester, tamano: const Size(400, 900));
    await ApiServiceCore.saveToken('de-una-cuenta-borrada');
    ApiServiceCore.alCaducarSesion = () => alPerderSesion(m.servicios);
    m.api.tarjetasDadas = [tarjetaPrueba(1)];
    await tester.pumpWidget(m.app(const HomeShell()));
    await asentar(tester);
    m.disco.datos['u7_biblioteca.json'] = '{}';

    final api = ApiConocimientoHttp(
      cliente: MockClient((r) async => http.Response('', 401, request: r)),
      baseUrl: 'https://ejemplo.test/api',
    );
    // La cola manda sus lecturas así: tampoco ella se lo calla.
    final envio = await api.enviarLectura(
      PeticionLectura(clave: 'c', pildoraId: 1, leidaUtc: m.ahora),
    );
    m.usuario = null;
    await asentar(tester);
    await asentar(tester);

    expect(envio, isA<LecturaFallida>());
    expect(find.byType(HomeShell), findsNothing);
    expect(
      tester.widget<LoginScreen>(find.byType(LoginScreen)).sesionCaducada,
      isTrue,
    );
    expect(seguro, isEmpty);
    expect(m.disco.datos, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets(
    'borrar la cuenta desde el Perfil tampoco deja copias; volver sin '
    'borrarla, sí',
    (tester) async {
      pantalla(tester, tamano: const Size(400, 900));
      await tester.pumpWidget(
        m.app(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                key: const ValueKey('abrir_menu'),
                onPressed: () => abrirMenuConocimiento(
                  context,
                  usuarioId: 7,
                  alturaBarra: 80,
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      final core = await NordayCoreLocalizations.delegate.load(
        const Locale('es'),
      );
      m.disco.datos['u7_biblioteca.json'] = '{}';
      Future<void> abrirPerfil() async {
        await tester.tap(find.byKey(const ValueKey('abrir_menu')));
        await asentar(tester);
        await tester.tap(find.text(core.perfilTitulo));
        await asentar(tester);
        expect(find.byType(PerfilScreen), findsOneWidget);
      }

      await abrirPerfil();
      nordayNavigatorKey.currentState!.pop();
      await asentar(tester);
      expect(m.disco.datos, isNotEmpty);

      await abrirPerfil();
      // Lo que hace el Perfil al borrarla: la sesión ya no está, y se va a la
      // bienvenida quitándolo todo.
      m.usuario = null;
      nordayNavigatorKey.currentState!.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        (_) => false,
      );
      await asentar(tester);
      expect(m.disco.datos, isEmpty);
    },
  );
}
