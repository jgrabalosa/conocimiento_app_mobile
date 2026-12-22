import 'package:conocimiento_app_mobile/services/ajustes_lectura.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('de serie: paso 1 (20) y el papel a juego', () async {
    final a = await leerAjustesLectura();
    expect(a.paso, 1);
    expect(a.papel, Papel.aJuego);
    expect(a.cuerpo, 20);
    expect(a.factor, 1);
  });

  test('los cinco cuerpos y su factor', () {
    expect(AjustesLectura.cuerpos, [17, 20, 23, 27, 32]);
    expect(
      [for (var i = 0; i < 5; i++) AjustesLectura(paso: i).factor],
      [17 / 20, 1, 23 / 20, 27 / 20, 32 / 20],
    );
  });

  test('guardar y releer', () async {
    await guardarAjustesLectura(
      const AjustesLectura(paso: 3, papel: Papel.sepia),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('conocimiento_lectura_paso'), 3);
    expect(prefs.getString('conocimiento_lectura_papel'), 'sepia');
    expect(
      await leerAjustesLectura(),
      const AjustesLectura(paso: 3, papel: Papel.sepia),
    );
  });

  test('un valor que no se entiende es lo de serie', () async {
    SharedPreferences.setMockInitialValues({
      'conocimiento_lectura_paso': 9,
      'conocimiento_lectura_papel': 'papiro',
    });
    expect(await leerAjustesLectura(), const AjustesLectura());
    SharedPreferences.setMockInitialValues({
      'conocimiento_lectura_paso': 'grande',
      'conocimiento_lectura_papel': 3,
    });
    expect(await leerAjustesLectura(), const AjustesLectura());
  });

  test('un papel bueno con un paso roto conserva el papel', () async {
    SharedPreferences.setMockInitialValues({
      'conocimiento_lectura_paso': -1,
      'conocimiento_lectura_papel': 'oscuro',
    });
    expect(
      await leerAjustesLectura(),
      const AjustesLectura(papel: Papel.oscuro),
    );
  });

  test('los servicios cargan lo guardado y aplican lo elegido', () async {
    SharedPreferences.setMockInitialValues({
      'conocimiento_lectura_paso': 4,
      'conocimiento_lectura_papel': 'claro',
    });
    final m = Montaje();
    expect(m.servicios.lectura.value, const AjustesLectura());
    await m.servicios.cargarLectura();
    expect(
      m.servicios.lectura.value,
      const AjustesLectura(paso: 4, papel: Papel.claro),
    );
    m.servicios.ajustarLectura(const AjustesLectura(paso: 0));
    expect(m.servicios.lectura.value.paso, 0);
    await Future<void>.delayed(Duration.zero);
    expect(
      (await SharedPreferences.getInstance()).getInt(
        'conocimiento_lectura_paso',
      ),
      0,
    );
  });

  test('cerrar sesión no lo borra', () async {
    // El core, al cerrar sesión, borra solo estas cinco claves
    // (`ApiServiceCore._clavesSesion`); lo demás es del móvil. Aquí no se llama
    // a `logout()` (necesita Firebase y el almacén seguro): se hace lo mismo.
    SharedPreferences.setMockInitialValues({
      'usuarioId': 7,
      'nombre': 'Prueba',
      'username': 'prueba',
      'email': 'prueba@example.com',
      'proveedorAuth': 'EMAIL',
    });
    await guardarAjustesLectura(
      const AjustesLectura(paso: 2, papel: Papel.oscuro),
    );
    final prefs = await SharedPreferences.getInstance();
    for (final clave in const [
      'usuarioId',
      'nombre',
      'username',
      'email',
      'proveedorAuth',
    ]) {
      await prefs.remove(clave);
    }
    expect(prefs.containsKey('usuarioId'), isFalse);
    expect(
      await leerAjustesLectura(),
      const AjustesLectura(paso: 2, papel: Papel.oscuro),
    );
  });
}
