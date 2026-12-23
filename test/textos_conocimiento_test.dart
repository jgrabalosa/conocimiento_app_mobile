import 'dart:convert';
import 'dart:io';

import 'package:conocimiento_app_mobile/l10n/textos_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

void main() {
  tearDown(TextosApp.reiniciar);

  testWidgets('los textos del core hablan de Conocimiento, no de hábitos', (
    tester,
  ) async {
    registrarTextosConocimiento();
    late BuildContext c;
    await tester.pumpWidget(
      Montaje().pestana(
        Builder(
          builder: (contexto) {
            c = contexto;
            return const SizedBox();
          },
        ),
      ),
    );
    final textos = {
      'nombre': TextosApp.nombreDe(c),
      'lema': TextosApp.lemaLoginDe(c),
      'actualizar': TextosApp.actualizacionObligatoriaDe(c),
      'pie': TextosApp.pieBienvenidaDe(c) ?? '',
      'guardar': TextosApp.invitadoGuardarDe(c),
      'perfil': TextosApp.invitadoPerfilDe(c),
      'borrar': TextosApp.invitadoBorrarDe(c),
    };
    for (final e in textos.entries) {
      expect(e.value, isNotEmpty, reason: e.key);
      expect(e.value.toLowerCase(), isNot(contains('hábitos')), reason: e.key);
    }
    // El de borrar la cuenta sí los nombra: borra lo de todas las apps.
    expect(TextosApp.eliminarCuentaDe(c), contains('hábitos'));
    expect(TextosApp.pestanasDe(c), hasLength(4));
  });

  test('en pantalla nunca se dice rama, ruta ni nivel', () {
    final textos =
        jsonDecode(File('lib/l10n/app_es.arb').readAsStringSync())
            as Map<String, Object?>;
    final jerga = RegExp(
      r'\b(ramas?|rutas?|nivel|niveles)\b',
      caseSensitive: false,
    );
    final mal = [
      for (final MapEntry(:key, :value) in textos.entries)
        if (value is String && jerga.hasMatch(value)) '$key: $value',
    ];
    expect(textos, isNotEmpty);
    expect(mal, isEmpty);
  });
}
