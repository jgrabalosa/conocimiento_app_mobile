import 'package:conocimiento_app_mobile/models/pestana.dart';
import 'package:conocimiento_app_mobile/screens/biblioteca_screen.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/match_screen.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/arranque.dart';
import 'package:conocimiento_app_mobile/widgets/celda_pildora.dart';
import 'package:conocimiento_app_mobile/widgets/error_carga.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

Finder _clave(String c) => find.byKey(ValueKey(c));

const _biblioteca = '''
{"porLeer": [5], "temas": [{"id": 1, "codigo": "mente", "nombre": "Mente", "color": "#8C7BD6", "subtemas": [
  {"id": 4, "titulo": "Farolas", "elegido": true, "leidas": 1, "total": 3, "medallas": [], "pildoras": [
    {"id": 3, "estado": "LEIDA", "titulo": "La de antes", "minutos": 2, "version": 1},
    {"id": 5, "estado": "POR_LEER", "titulo": "La guardada", "minutos": 2, "version": 1},
    {"id": 6, "estado": "TAPADA", "abierta": true}]}]}]}''';

const _pildora = '''
{"id": 5, "titulo": "La guardada", "gancho": "¿Y sin red?", "minutos": 2, "version": 1, "leida": false,
 "tarjetas": [{"orden": 1, "tipo": "CONTENIDO", "texto": "Se lee igual."}]}''';

void main() {
  http.runWithClient(
    () => ApiServiceCore.cliente,
    () => MockClient((_) async => http.Response('{}', 404)),
  );

  late Montaje m;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    m = Montaje();
    m.permisoAvisos = true;
    m.disco.datos.addAll({
      'u7_biblioteca.json': _biblioteca,
      'u7_p5_v1.json': _pildora,
    });
    for (final metodo in ['biblioteca', 'pildora', 'match']) {
      m.api.errores[metodo] = sinRed;
    }
  });

  testWidgets('la Biblioteca sale de la copia y lo dice; la guardada se abre y '
      'acaba en la cola', (tester) async {
    pantalla(tester, tamano: const Size(400, 1200));
    final t = await textos();
    await tester.pumpWidget(m.pestana(const BibliotecaScreen(activa: true)));
    await asentar(tester);
    expect(find.text(t.bibliotecaSinConexion), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);

    await tester.tap(_clave('por_leer_5'));
    await asentar(tester);
    expect(find.text('¿Y sin red?'), findsOneWidget);
    m.api.envios.add(const LecturaFallida(sinRed));
    await tester.tap(_clave('pildora_siguiente'));
    await asentar(tester);
    await tester.tap(_clave('pildora_terminar'));
    await asentar(tester);
    expect(find.text(t.finGuardada), findsOneWidget);
    expect(m.cola.pendientes.value.single.peticion.pildoraId, 5);

    // Ya cuenta como leída, aunque el servidor aún no lo sepa.
    await tester.tap(_clave('fin_biblioteca'));
    await asentar(tester);
    expect(find.byType(PildoraScreen), findsNothing);
    expect(find.text('2/3'), findsOneWidget);
    expect(_clave('por_leer_5'), findsNothing);
    expect(find.byType(CeldaPildora), findsNWidgets(2));
  });

  testWidgets('una que no está guardada dice que no hay conexión', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 1200));
    await tester.pumpWidget(m.pestana(const BibliotecaScreen(activa: true)));
    await asentar(tester);
    await tester.tap(_clave('celda_3'));
    await asentar(tester);
    expect(find.byType(ErrorCarga), findsOneWidget);
  });

  testWidgets('al volver a la pestaña con red, lo del servidor', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(400, 1200));
    Future<void> montar(bool activa) async {
      await tester.pumpWidget(m.pestana(BibliotecaScreen(activa: activa)));
      await asentar(tester);
    }

    await montar(true);
    expect(_clave('biblioteca_sin_conexion'), findsOneWidget);
    await montar(false);
    m.api.errores.clear();
    await montar(true);
    expect(_clave('biblioteca_sin_conexion'), findsNothing);
  });

  testWidgets('Match dice que necesita conexión y manda a las guardadas', (
    tester,
  ) async {
    final t = await textos();
    await tester.pumpWidget(m.pestana(const MatchScreen()));
    await asentar(tester);
    expect(find.text(t.matchSinConexionTitulo), findsOneWidget);
    expect(find.text(t.matchSinConexionTexto(1)), findsOneWidget);
    await tester.tap(_clave('estado_vacio_accion'));
    expect(m.servicios.pestanaPedida.value, PestanaConocimiento.biblioteca);

    m.api.errores.clear();
    m.api.tarjetasDadas = [tarjetaPrueba(1)];
    await tester.tap(_clave('match_error_otra'));
    await asentar(tester);
    expect(find.textContaining('Gancho 1:'), findsOneWidget);
  });

  testWidgets('Match sin nada guardado: reintentar o la Biblioteca', (
    tester,
  ) async {
    m.disco.datos.clear();
    await tester.pumpWidget(m.pestana(const MatchScreen()));
    await asentar(tester);
    expect(find.byType(ErrorCarga), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  group('el shell', () {
    testWidgets('al entrar borra lo de otra cuenta y prepara las copias', (
      tester,
    ) async {
      m.api.errores.clear();
      m.disco.datos['u9_p1_v1.json'] = '{}';
      await tester.pumpWidget(m.app(const HomeShell()));
      await asentar(tester);
      expect(m.disco.datos.keys, isNot(contains('u9_p1_v1.json')));

      // Varios cambios seguidos, una sola lectura de la Biblioteca.
      m.servicios.avisarCambio();
      m.servicios.avisarCambio();
      expect(m.api.llamadas, isNot(contains('biblioteca')));
      m.programadorCopias.acciones.last();
      await asentar(tester);
      expect(m.api.llamadas.where((l) => l == 'biblioteca'), hasLength(1));
    });

    testWidgets('al esconderse la app no se espera', (tester) async {
      m.api.errores.clear();
      await tester.pumpWidget(m.app(const HomeShell()));
      await asentar(tester);
      m.servicios.avisarCambio();
      for (final e in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(e);
      }
      await asentar(tester);
      expect(m.api.llamadas, contains('biblioteca'));
      for (final e in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(e);
      }
    });
  });

  testWidgets('cerrar la sesión borra lo guardado', (tester) async {
    await tester.pumpWidget(
      m.app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => cerrarSesion(context),
            child: const Text('salir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('salir'));
    await asentar(tester);
    expect(m.disco.datos, isEmpty);
  });
}
