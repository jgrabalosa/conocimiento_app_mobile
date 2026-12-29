// Sin red solo se ofrece lo que falta por leer, y los avisos no tapan los
// botones.
import 'dart:async';

import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/match_screen.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_uso.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('leída la única guardada, ya no se ofrece', (t) async {
    pantalla(t, tamano: movil);
    final l = await textos();
    final m = montaje();
    m.disco.datos['u7_p1_v1.json'] =
        '{"id":1,"titulo":"La guardada","tarjetas":[{"orden":1,"tipo":"FINAL","texto":"Una idea."}]}';
    m.api.errores.addAll({
      'match': sinRed,
      'pildora': sinRed,
      'biblioteca': sinRed,
    });
    m.api.envios.addAll([
      for (var i = 0; i < 9; i++) const LecturaFallida(sinRed),
    ]);
    await t.pumpWidget(m.app(const HomeShell()));
    await asentar(t);
    expect(find.text(l.matchSinConexionTexto(1)), findsOneWidget);
    unawaited(abrirPildora(t.element(find.byType(MatchScreen)), 1));
    await asentar(t);
    await hastaLaUltima(t);
    await toca(t, k('pildora_terminar'));
    expect(find.text(l.finGuardada), findsOneWidget);
    await toca(t, k('fin_otra'));
    await toca(t, k('match_error_otra'));
    expect(find.text(l.matchSinConexionTexto(1)), findsNothing);
  });

  testWidgets('el aviso de que no se ha guardado no tapa «Siguiente»', (
    t,
  ) async {
    pantalla(t, tamano: movil);
    final m = montaje();
    m.api.errores['guardar'] = sinRed;
    await abre(t, m);
    await toca(t, k('pildora_siguiente'));
    await toca(t, k('pildora_guardar').hitTestable().first);
    final aviso = t.getRect(
      find
          .descendant(
            of: find.byType(SnackBar),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(aviso.overlaps(t.getRect(k('pildora_siguiente'))), isFalse);
  });

  testWidgets('una píldora que no se abre lo dice con sus palabras', (t) async {
    pantalla(t, tamano: movil);
    final m = montaje();
    m.api.pildorasDadas = {};
    await abre(t, m);
    expect(find.text((await textos()).pildoraErrorAbrir), findsOneWidget);
  });
}
