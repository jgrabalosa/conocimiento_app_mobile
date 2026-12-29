// Lo común de los `uso_*_test.dart`: la app usada con prisa, sin red o con TalkBack.
import 'dart:async';

import 'package:conocimiento_app_mobile/models/biblioteca.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

export 'montaje.dart';

Finder k(String c) => find.byKey(ValueKey(c));
Finder carta(int id) => find.textContaining('Gancho $id:');
const movil = Size(393, 820);

Future<void> toca(WidgetTester t, Finder f) async {
  await t.tap(f);
  await asentar(t);
}

/// Dos toques en el mismo sitio, con [ms] entre los dos.
Future<void> dosToques(WidgetTester t, Finder f, int ms) async {
  final donde = t.getCenter(f);
  await t.tapAt(donde);
  await t.pump();
  for (var x = 0; x < ms; x += 10) {
    await t.pump(const Duration(milliseconds: 10));
  }
  await t.tapAt(donde);
  await asentar(t);
}

/// Ocho cartas en Match, la 1 por leer en la Biblioteca y un tema apagado (Bancos).
Montaje montaje({ApiFalsa? api}) {
  final m = Montaje(api: api)..permisoAvisos = true;
  m.api
    ..tarjetasDadas = [for (var i = 1; i <= 8; i++) tarjetaPrueba(i)]
    ..temasDados = temasPrueba()
    ..pildorasDadas = {for (var i = 1; i <= 8; i++) i: pildoraPrueba(id: i)}
    ..bibliotecaDada = Biblioteca(
      porLeer: const [1],
      temas: [
        TemaColeccion(
          id: 1,
          codigo: 'mente',
          nombre: 'Mente',
          color: '#8C7BD6',
          colecciones: [
            coleccionPrueba(leidas: 2, porLeer: 1, tapadas: 5, desde: -1),
            coleccionPrueba(
              id: 9,
              titulo: 'Bancos',
              elegido: false,
              leidas: 1,
              porLeer: 0,
              tapadas: 3,
              desde: 31,
            ),
          ],
        ),
        TemaColeccion(
          id: 2,
          codigo: 'filosofia',
          nombre: 'Filosofía',
          color: '#D9663F',
          colecciones: [
            coleccionPrueba(
              id: 10,
              titulo: 'Mesas',
              leidas: 1,
              porLeer: 0,
              tapadas: 3,
              desde: 51,
            ),
          ],
        ),
      ],
    );
  return m;
}

/// La píldora encima de una pantalla vacía, para poder salir de ella.
Future<void> abre(WidgetTester t, Montaje m, {int id = 3}) async {
  await t.pumpWidget(m.app(const Scaffold()));
  unawaited(
    nordayNavigatorKey.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => PildoraScreen(pildoraId: id)),
    ),
  );
  await asentar(t);
}

Future<void> hastaLaUltima(WidgetTester t) async {
  while (k('pildora_siguiente').evaluate().isNotEmpty) {
    await toca(t, k('pildora_siguiente'));
  }
}

int lecturas(Montaje m) =>
    m.api.llamadas.where((l) => l.startsWith('enviarLectura')).length;
