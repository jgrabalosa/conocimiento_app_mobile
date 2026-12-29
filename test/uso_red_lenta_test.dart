// Con mala red no se deja a nadie mirando una rueda ni un botón mudo.
import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/servicios_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_uso.dart';

/// Tarda lo que el tope de verdad (`ApiServiceCore.timeoutNormal`).
class _ApiColgada extends ApiFalsa {
  @override
  Future<ResultadoEnvioLectura> enviarLectura(PeticionLectura p) async {
    await Future<void>.delayed(const Duration(seconds: 15));
    return const LecturaFallida(sinRed);
  }
}

/// Mirar si falta la identidad tarda 3 s, como el tope de `identidadPendiente`.
ServiciosConocimiento _lentos(ServiciosConocimiento s) => ServiciosConocimiento(
  api: s.api,
  colaLecturas: s.colaLecturas,
  copias: s.copias,
  usuarioActual: s.usuarioActual,
  cargarMascota: s.cargarMascota,
  recargarIdentidad: s.recargarIdentidad,
  precargarCuarto: s.precargarCuarto,
  celebrar: s.celebrar,
  compartir: s.compartir,
  preguntarComoNosConociste: s.preguntarComoNosConociste,
  ofrecerIdentidad: s.ofrecerIdentidad,
  permisoAvisos: s.permisoAvisos,
  pedirAvisos: s.pedirAvisos,
  encuestaPendiente: s.encuestaPendiente,
  identidadPendiente: (_) async {
    await Future<void>.delayed(const Duration(seconds: 3));
    return false;
  },
  guardarNori: s.guardarNori,
  ahora: s.ahora,
  nuevaClave: s.nuevaClave,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a los 5 s de «Terminar», ya no hay rueda', (t) async {
    pantalla(t, tamano: movil);
    final m = montaje(api: _ApiColgada());
    await abre(t, m);
    await hastaLaUltima(t);
    await t.tap(k('pildora_terminar'));
    for (var i = 0; i < 50; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(m.almacen.datos, isNotEmpty, reason: 'guardada ya está');
    final rueda = find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
    await t.pump(const Duration(seconds: 12));
    await asentar(t);
    expect(rueda, isFalse);
  });

  testWidgets('«Otra», el segundo día: se nota que se ha pulsado', (t) async {
    pantalla(t, tamano: movil);
    SharedPreferences.setMockInitialValues({
      'conocimiento_primer_reto_7': '2026-11-17',
      'conocimiento_avisos_preguntado_7': true,
    });
    final m = montaje();
    m.servicios = _lentos(m.servicios);
    await abre(t, m);
    await hastaLaUltima(t);
    await toca(t, k('pildora_terminar'));
    await t.tap(k('fin_otra'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final fuera = find.byType(PildoraScreen).evaluate().isEmpty;
    final apagado =
        !fuera && t.widget<ElevatedButton>(k('fin_otra')).onPressed == null;
    await t.pump(const Duration(seconds: 4));
    await asentar(t);
    expect(fuera || apagado, isTrue);
  });
}
