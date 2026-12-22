import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/cola_lecturas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'falsos.dart';

final _hoy = DateTime.utc(2026, 11, 18, 9);

PeticionLectura _lectura(String clave, {int id = 3, DateTime? leida}) =>
    PeticionLectura(clave: clave, pildoraId: id, leidaUtc: leida ?? _hoy);

const _aceptada = LecturaAceptada(ResultadoLectura(), nueva: true);
const _sinRed = LecturaFallida(sinRed);
const _error503 = LecturaFallida(ApiException(TipoErrorApi.servidor));

class _Mundo {
  _Mundo() {
    cola = _crear();
  }

  final api = ApiFalsa();
  final almacen = AlmacenFalso();
  final programador = ProgramadorFalso();
  DateTime ahora = _hoy;
  int? usuario = 7;
  late ColaLecturas cola;

  ColaLecturas _crear() => ColaLecturas(
    api: api,
    usuarioActual: () async => usuario,
    ahora: () => ahora,
    almacen: almacen,
    programar: programador.call,
  );

  /// Otra cola sobre el mismo almacén: como tras matar la app.
  ColaLecturas otra() => _crear();
}

void main() {
  test('aceptada: sale de la cola y resultadoDe la da', () async {
    final w = _Mundo();
    w.api.envios.add(_aceptada);
    await w.cola.encolar(_lectura('a'), usuarioId: 7);
    await w.cola.procesar();
    expect(w.cola.pendientes.value, isEmpty);
    expect(w.cola.resultadoDe('a'), isA<LecturaAceptada>());
    expect(w.cola.resultadoDe('zzz'), isNull);
  });

  test(
    'sin red se queda, con 1 intento y a 30 s; reintenta lo mismo',
    () async {
      final w = _Mundo();
      w.api.envios.addAll([_sinRed, _aceptada]);
      await w.cola.encolar(_lectura('a'), usuarioId: 7);
      await w.cola.procesar();
      final p = w.cola.pendientes.value.single;
      expect(p.intentos, 1);
      expect(p.proximoIntentoUtc, _hoy.add(const Duration(seconds: 30)));
      expect(w.programador.esperas, [const Duration(seconds: 30)]);

      await w.cola.procesar(forzar: true);
      expect(w.cola.pendientes.value, isEmpty);
      expect(w.api.lecturas.map((l) => l.toJson()), [
        _lectura('a').toJson(),
        _lectura('a').toJson(),
      ]);
    },
  );

  test('la espera se dobla y no pasa de 30 min', () {
    final c = _Mundo().cola;
    expect(
      [
        for (final i in [1, 2, 3, 4, 5, 6, 7, 8, 50]) c.esperaTras(i).inSeconds,
      ],
      [30, 60, 120, 240, 480, 960, 1800, 1800, 1800],
    );
  });

  test('409 y 404: fuera y sin reintento', () async {
    final w = _Mundo();
    w.api.envios.addAll([
      const LecturaRechazada(409, null),
      const LecturaRechazada(404, 'no existe'),
    ]);
    await w.cola.encolar(_lectura('a'), usuarioId: 7);
    await w.cola.encolar(_lectura('b'), usuarioId: 7);
    await w.cola.procesar();
    expect(w.cola.pendientes.value, isEmpty);
    expect(w.api.lecturas, hasLength(2));
    expect(w.programador.esperas, isEmpty);
    await w.cola.procesar(forzar: true);
    expect(w.api.lecturas, hasLength(2));
  });

  test('503: se queda, y las demás se intentan igual', () async {
    final w = _Mundo();
    w.api.envios.addAll([_error503, _aceptada]);
    await w.cola.encolar(_lectura('a'), usuarioId: 7);
    await w.cola.encolar(_lectura('b'), usuarioId: 7);
    await w.cola.procesar();
    expect(w.api.lecturas.map((l) => l.clave), ['a', 'b']);
    expect(w.cola.pendientes.value.map((e) => e.clave), ['a']);
  });

  test('sin red, solo se intenta la primera y las dos siguen', () async {
    final w = _Mundo();
    w.api.envios.addAll([_sinRed]);
    await w.cola.encolar(_lectura('a'), usuarioId: 7);
    await w.cola.encolar(_lectura('b'), usuarioId: 7);
    await w.cola.procesar();
    expect(w.api.lecturas.map((l) => l.clave), ['a']);
    expect(w.cola.pendientes.value.map((e) => e.clave), ['a', 'b']);
  });

  test(
    'sobrevive a crear otra cola; la misma clave no entra dos veces',
    () async {
      final w = _Mundo();
      expect(await w.cola.encolar(_lectura('a'), usuarioId: 7), isTrue);
      expect(await w.cola.encolar(_lectura('a'), usuarioId: 7), isTrue);
      expect(w.cola.pendientes.value, hasLength(1));
      final otra = w.otra();
      await otra.cargar();
      expect(otra.pendientes.value.single.clave, 'a');
      expect(otra.pendientes.value.single.usuarioId, 7);
      expect(otra.pendientes.value.single.peticion.leidaUtc, _hoy);
    },
  );

  test('lo de otro usuario no se envía ni programa temporizador', () async {
    final w = _Mundo();
    await w.cola.encolar(_lectura('a'), usuarioId: 8);
    await w.cola.procesar(forzar: true);
    expect(w.api.lecturas, isEmpty);
    expect(w.programador.esperas, isEmpty);
    expect(w.cola.pendientes.value, hasLength(1));
  });

  test('si la cuenta cambia a mitad de pasada, se para', () async {
    final w = _Mundo();
    await w.cola.encolar(_lectura('a'), usuarioId: 7);
    await w.cola.encolar(_lectura('b'), usuarioId: 7);
    w.api.envios.add(_aceptada);
    // Tras el primer envío entra otra cuenta.
    final cola = ColaLecturas(
      api: w.api,
      usuarioActual: () async => w.api.lecturas.isEmpty ? 7 : 9,
      ahora: () => w.ahora,
      almacen: w.almacen,
      programar: w.programador.call,
    );
    await cola.procesar();
    expect(w.api.lecturas.map((l) => l.clave), ['a']);
    expect(cola.pendientes.value.map((e) => e.clave), ['b']);
  });

  test('cambiarDueno las pasa y las guarda', () async {
    final w = _Mundo();
    await w.cola.encolar(_lectura('a'), usuarioId: 5);
    await w.cola.encolar(_lectura('b'), usuarioId: 8);
    expect(await w.cola.cambiarDueno(de: 5, a: 7), 1);
    expect(w.cola.pendientes.value.map((e) => e.usuarioId), [7, 8]);
    final otra = w.otra();
    await otra.cargar();
    expect(otra.pendientes.value.map((e) => e.usuarioId), [7, 8]);
    // El cuerpo no cambia.
    expect(
      otra.pendientes.value.first.peticion.toJson(),
      _lectura('a').toJson(),
    );
  });

  test('cambiarDueno sin poder guardar: se quedan y da 0', () async {
    final w = _Mundo();
    await w.cola.encolar(_lectura('a'), usuarioId: 5);
    w.almacen.escrituraDevuelve = false;
    expect(await w.cola.cambiarDueno(de: 5, a: 7), 0);
    expect(w.cola.pendientes.value.single.usuarioId, 5);
  });

  test('a los 8 días se olvida sin enviarla', () async {
    final w = _Mundo();
    await w.cola.encolar(
      _lectura('a', leida: _hoy.subtract(const Duration(days: 8))),
      usuarioId: 7,
    );
    await w.cola.procesar(forzar: true);
    expect(w.api.lecturas, isEmpty);
    expect(w.cola.pendientes.value, isEmpty);
  });

  test('a los 6 se envía con su leidaUtc de entonces', () async {
    final w = _Mundo();
    final leida = _hoy.subtract(const Duration(days: 6));
    await w.cola.encolar(_lectura('a', leida: leida), usuarioId: 7);
    await w.cola.procesar();
    expect(w.api.lecturas.single.leidaUtc, leida);
  });

  test('si no se puede leer, encolar da false y no escribe encima', () async {
    final w = _Mundo();
    w.almacen.datos['conocimiento_cola_lecturas'] = 'viejo';
    w.almacen.lecturasQueFallan = 1;
    expect(await w.cola.encolar(_lectura('a'), usuarioId: 7), isFalse);
    expect(w.almacen.datos['conocimiento_cola_lecturas'], 'viejo');
    expect(w.cola.pendientes.value, isEmpty);
  });

  test('si no se puede escribir, false y la cola queda vacía', () async {
    for (final lanza in [false, true]) {
      final w = _Mundo();
      w.almacen.escrituraDevuelve = lanza;
      w.almacen.escrituraLanza = lanza;
      expect(await w.cola.encolar(_lectura('a'), usuarioId: 7), isFalse);
      expect(w.cola.pendientes.value, isEmpty);
    }
  });

  test(
    'dos procesar a la vez: una pasada detrás de otra, sin repetir',
    () async {
      final w = _Mundo();
      await w.cola.encolar(_lectura('a'), usuarioId: 7);
      final f1 = w.cola.procesar();
      final f2 = w.cola.procesar(forzar: true);
      await Future.wait([f1, f2]);
      expect(w.api.lecturas.map((l) => l.clave), ['a']);
      expect(w.cola.pendientes.value, isEmpty);
    },
  );
}
