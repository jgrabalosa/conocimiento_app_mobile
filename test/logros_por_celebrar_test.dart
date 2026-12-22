import 'package:conocimiento_app_mobile/services/logros_por_celebrar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<List<String>> llamadas;
  late LogrosPorCelebrar logros;

  setUp(() {
    llamadas = [];
    logros = LogrosPorCelebrar((c) async => llamadas.add(c));
  });

  test('celebra en orden y en una sola llamada', () {
    logros.anotar(['A', 'B']);
    logros.anotar(['C']);
    expect(llamadas, isEmpty);
    logros.celebrar();
    expect(llamadas, [
      ['A', 'B', 'C'],
    ]);
  });

  test('no repite uno anotado, ni aunque ya se celebrara', () {
    logros.anotar(['A', 'A']);
    logros.celebrar();
    logros.anotar(['A', 'B']);
    logros.celebrar();
    expect(llamadas, [
      ['A'],
      ['B'],
    ]);
  });

  test('sin pendientes no llama', () async {
    logros.celebrar();
    logros.anotar([]);
    logros.celebrar();
    logros.cerrar();
    await Future<void>.value();
    expect(llamadas, isEmpty);
  });

  test('celebrar vacía: una segunda vez no repite', () {
    logros.anotar(['A']);
    logros.celebrar();
    logros.celebrar();
    expect(llamadas, hasLength(1));
  });

  test('cerrar no llama en síncrono y sí en una microtarea', () async {
    logros.anotar(['A']);
    logros.cerrar();
    expect(llamadas, isEmpty);
    await Future<void>.value();
    expect(llamadas, [
      ['A'],
    ]);
  });

  test('anotar después de cerrar celebra al momento', () async {
    logros.cerrar();
    logros.anotar(['A']);
    expect(llamadas, [
      ['A'],
    ]);
    logros.anotar(['A', 'B']);
    expect(llamadas, [
      ['A'],
      ['B'],
    ]);
  });
}
