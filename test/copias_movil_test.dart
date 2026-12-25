import 'dart:async';
import 'dart:io';

import 'package:conocimiento_app_mobile/models/biblioteca.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/copias_movil.dart';
// Viene con flutter_test.
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'datos_prueba.dart';
import 'falsos.dart';

/// Una Biblioteca con esas por leer, en ese orden y esa versión.
Biblioteca _porLeer(Map<int, int> versiones) => Biblioteca(
  porLeer: versiones.keys.toList(),
  temas: [
    TemaColeccion(
      id: 1,
      colecciones: [
        Coleccion(
          cuenta: subtemaPrueba,
          celdas: [
            for (final MapEntry(:key, :value) in versiones.entries)
              Celda(id: key, estado: EstadoCelda.porLeer, version: value),
          ],
        ),
      ],
    ),
  ],
);

void main() {
  late ApiFalsa api;
  late CopiasFalsas disco;
  late CopiasMovil copias;
  int? usuario;

  setUp(() {
    usuario = 7;
    api = ApiFalsa();
    disco = CopiasFalsas();
    copias = CopiasMovil(
      api: api,
      usuarioActual: () async => usuario,
      almacen: disco,
    );
  });

  /// Las píldoras, de versión 1, que da el servidor.
  void servidor(Iterable<int> ids) =>
      api.pildorasDadas = {for (final id in ids) id: pildoraPrueba(id: id)};

  Future<void> reposo() => pumpEventQueue(times: 200);

  test(
    'al ver la Biblioteca se guardan ella y las que tiene por leer',
    () async {
      servidor([3, 5]);
      api
        ..bibliotecaDada = _porLeer({5: 1, 3: 1})
        ..bibliotecaJson = '{"porLeer":[5,3]}';
      final r = await copias.biblioteca();
      expect(r.deCopia, isFalse);
      await reposo();
      expect(disco.datos.keys, {
        'u7_biblioteca.json',
        'u7_p5_v1.json',
        'u7_p3_v1.json',
      });
      expect(await copias.guardadas(), {3, 5});
    },
  );

  test('las que ya no están por leer se borran, y una versión vieja se '
      'renueva', () async {
    servidor([3, 5]);
    disco.datos.addAll({
      'u7_p3_v0.json': 'vieja',
      'u7_p5_v1.json': 'buena',
      'u7_p8_v1.json': 'leída',
    });
    api.bibliotecaDada = _porLeer({5: 1, 3: 1});
    await copias.ponerAlDia();
    expect(disco.datos.keys, {
      'u7_p5_v1.json',
      'u7_biblioteca.json',
      'u7_p3_v1.json',
    });
    // La que estaba al día no se ha vuelto a bajar.
    expect(disco.datos['u7_p5_v1.json'], 'buena');
    expect(api.llamadas, isNot(contains('pildora 5')));
  });

  test('treinta como mucho, las primeras de la lista', () async {
    servidor([for (var i = 1; i <= 40; i++) i]);
    api.bibliotecaDada = _porLeer({for (var i = 40; i >= 1; i--) i: 1});
    await copias.ponerAlDia();
    expect(await copias.guardadas(), {for (var i = 40; i > 10; i--) i});
  });

  test('sin red sale lo guardado, y se dice', () async {
    disco.datos['u7_biblioteca.json'] = '{"porLeer":[5]}';
    disco.datos['u7_p5_v1.json'] = '{"id":5,"titulo":"De la copia"}';
    api.errores
      ..['biblioteca'] = sinRed
      ..['pildora'] = sinRed;
    final r = await copias.biblioteca();
    expect(r.deCopia, isTrue);
    expect(r.biblioteca.porLeer, [5]);
    expect((await copias.pildora(5)).resumen.titulo, 'De la copia');
    // De la que no hay copia, lo que pasó.
    await expectLater(copias.pildora(6), throwsA(sinRed));
  });

  test('un error que no es de red no lo tapa la copia', () async {
    disco.datos['u7_p5_v1.json'] = '{"id":5}';
    api.errores['pildora'] = errorApi(MotivoError.nivelCerrado);
    await expectLater(copias.pildora(5), throwsA(isA<ErrorConocimiento>()));
    expect(disco.datos, contains('u7_p5_v1.json'));
  });

  test('una que ya no está se borra', () async {
    disco.datos['u7_p5_v1.json'] = '{"id":5}';
    await expectLater(copias.pildora(5), throwsA(isA<ErrorConocimiento>()));
    await reposo();
    expect(disco.datos, isEmpty);
  });

  test('abrir una sin leer la guarda; una leída, no', () async {
    api.pildorasDadas = {
      3: pildoraPrueba(),
      4: pildoraPrueba(id: 4, leida: true),
    };
    await copias.pildora(3);
    await copias.pildora(4);
    await reposo();
    expect(disco.datos.keys, {'u7_p3_v1.json'});
  });

  test('una copia rota es como no tenerla', () async {
    disco.datos['u7_biblioteca.json'] = '{"porLeer":[5';
    api.errores['biblioteca'] = sinRed;
    await expectLater(copias.biblioteca(), throwsA(sinRed));
  });

  test('cada usuario ve lo suyo; al salir se borra todo', () async {
    disco.datos.addAll({'u7_p5_v1.json': '{"id":5}', 'u9_p6_v1.json': '{}'});
    expect(await copias.guardadas(), {5});
    usuario = 9;
    expect(await copias.guardadas(), {6});
    await copias.borrarTodo(salvo: 9);
    expect(disco.datos.keys, {'u9_p6_v1.json'});
    await copias.borrarTodo();
    expect(disco.datos, isEmpty);
  });

  test('si sale de la cuenta a medias, no se guarda nada más', () async {
    servidor([3, 5]);
    api.bibliotecaDada = _porLeer({5: 1, 3: 1});
    unawaited(copias.ponerAlDia());
    usuario = null;
    await reposo();
    expect(disco.datos, isEmpty);
    expect(api.llamadas, ['biblioteca']);
  });

  test('con el disco lleno se sigue igual', () async {
    servidor([3]);
    api.bibliotecaDada = _porLeer({3: 1});
    disco.falla = true;
    expect((await copias.biblioteca()).biblioteca.porLeer, [3]);
    expect((await copias.pildora(3)).resumen.id, 3);
    await reposo();
    expect(await copias.guardadas(), isEmpty);
  });

  group('FicherosDelMovil', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final mensajero =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const canal = MethodChannel('plugins.flutter.io/path_provider');
    late Directory carpeta;

    setUp(() async {
      carpeta = await Directory.systemTemp.createTemp('copias');
      mensajero.setMockMethodCallHandler(canal, (_) async => carpeta.path);
    });
    tearDown(() async {
      mensajero.setMockMethodCallHandler(canal, null);
      await carpeta.delete(recursive: true);
    });

    test('escribe, lee, lista y borra, con tildes', () async {
      const f = FicherosDelMovil();
      expect(await f.nombres(), isEmpty);
      await f.escribir('u7_p3_v1.json', '¿Qué tal, señor?');
      await f.escribir('u7_p3_v1.json', '¿Otra vez, señor?');
      expect(await f.nombres(), ['u7_p3_v1.json']);
      expect(await f.leer('u7_p3_v1.json'), '¿Otra vez, señor?');
      expect(await f.leer('otra'), isNull);
      await f.borrar('u7_p3_v1.json');
      await f.borrar('u7_p3_v1.json');
      expect(await f.nombres(), isEmpty);
    });
  });

  group('sin esperar al servidor (P11, D-157)', () {
    test('la última Biblioteca, sin preguntar a nadie', () async {
      expect(await copias.ultimaBiblioteca(), isNull);
      disco.datos['u7_biblioteca.json'] = '{"porLeer":[5],"temas":[]}';
      expect((await copias.ultimaBiblioteca())?.porLeer, [5]);
      expect(api.llamadas, isEmpty);
    });

    test('si el servidor tarda, la copia; si no hay copia, se le espera', () {
      fakeAsync((reloj) {
        disco.datos['u7_p5_v1.json'] = '{"id":5,"titulo":"De la copia"}';
        servidor([5, 6]);
        final espera = api.esperas['pildora'] = Completer<void>();
        String? cinco, seis;
        copias.pildora(5).then((p) => cinco = p.resumen.titulo);
        copias.pildora(6).then((p) => seis = p.resumen.titulo);
        reloj.elapse(const Duration(seconds: 1));
        expect(cinco, isNull);
        reloj.elapse(const Duration(seconds: 1));
        expect(cinco, 'De la copia');
        expect(seis, isNull);

        espera.complete();
        reloj.elapse(Duration.zero);
        expect(seis, isNotNull);
        // Lo del servidor, aunque llegue tarde, renueva la copia.
        expect(disco.datos['u7_p5_v1.json'], contains('Copia 5'));
      });
    });

    test('si contesta a tiempo, lo suyo', () async {
      disco.datos['u7_p5_v1.json'] = '{"id":5,"titulo":"De la copia"}';
      servidor([5]);
      expect((await copias.pildora(5)).resumen.titulo, isNot('De la copia'));
    });
  });

  group('la idea de ayer (P12, D-157)', () {
    final lunes = DateTime(2026, 12, 21, 22);

    test('sale desde el día siguiente y hasta que se contesta', () async {
      await copias.apuntarRecuerdo(pildoraPrueba(id: 5), lunes);
      expect(await copias.recuerdoDeHoy(DateTime(2026, 12, 21, 23)), isNull);
      final martes = DateTime(2026, 12, 22, 0, 5);
      final r = await copias.recuerdoDeHoy(martes);
      expect(r?.pildoraId, 5);
      expect(r?.idea, isNotEmpty);
      expect(r?.idea, isNot(contains('Cómo aplicarlo hoy')));
      expect(r?.gancho, resumenPrueba().gancho);

      await copias.olvidarRecuerdo();
      expect(await copias.recuerdoDeHoy(martes), isNull);
    });

    test('pasada una semana ya no sale', () async {
      await copias.apuntarRecuerdo(pildoraPrueba(id: 5), lunes);
      expect(await copias.recuerdoDeHoy(DateTime(2026, 12, 28)), isNotNull);
      expect(await copias.recuerdoDeHoy(DateTime(2026, 12, 29)), isNull);
    });

    test('es de cada usuario, no cuenta como píldora guardada y se borra al '
        'salir', () async {
      await copias.apuntarRecuerdo(pildoraPrueba(id: 5), lunes);
      expect(await copias.guardadas(), isEmpty);
      usuario = 9;
      expect(await copias.recuerdoDeHoy(DateTime(2026, 12, 22)), isNull);
      await copias.borrarTodo();
      expect(disco.datos, isEmpty);
    });

    test('uno roto es como no tenerlo', () async {
      disco.datos['u7_recuerdo.json'] = '{"pildora":5}';
      expect(await copias.recuerdoDeHoy(lunes), isNull);
    });
  });
}
