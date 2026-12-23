import 'dart:async';

import 'package:conocimiento_app_mobile/models/aviso.dart';
import 'package:conocimiento_app_mobile/widgets/ajuste_aviso.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

Future<Montaje> _abrir(WidgetTester tester, {Montaje? montaje}) async {
  final m = montaje ?? Montaje();
  await tester.pumpWidget(
    m.pestana(const SingleChildScrollView(child: AjusteAviso())),
  );
  await asentar(tester);
  return m;
}

final _interruptor = find.descendant(
  of: find.byKey(const ValueKey('aviso_activo')),
  matching: find.byType(Switch),
);

/// Guardar el aviso espera a que el test lo suelte.
class _ApiLenta extends ApiFalsa {
  final Completer<void> suelta = Completer<void>();

  @override
  Future<AvisoDiario> guardarAviso(AvisoDiario aviso) async {
    await suelta.future;
    return super.guardarAviso(aviso);
  }
}

void main() {
  testWidgets('enseña lo que da la API', (tester) async {
    final m = Montaje();
    m.api.avisoDado = const AvisoDiario(activo: true, hora: '08:30');
    await _abrir(tester, montaje: m);
    final t = await textos();

    expect(find.text(t.avisoTitulo), findsOneWidget);
    expect(tester.widget<Switch>(_interruptor).value, isTrue);
    expect(find.text('8:30'), findsOneWidget);
  });

  testWidgets('con los avisos del móvil cerrados lo dice, y al darlos se '
      'quita', (tester) async {
    final m = await _abrir(tester);
    final t = await textos();
    expect(find.text(t.avisoSinPermiso), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('aviso_permiso')));
    await asentar(tester);

    expect(m.avisosPedidos, [7]);
    expect(m.ajustesAbiertos, 0);
    expect(find.text(t.avisoSinPermiso), findsNothing);
  });

  testWidgets('si Android ya no pregunta, abre sus ajustes y al volver lo '
      'mira', (tester) async {
    final m = Montaje()..ajustesBloqueados = true;
    await _abrir(tester, montaje: m);
    final t = await textos();

    await tester.tap(find.byKey(const ValueKey('aviso_permiso')));
    await asentar(tester);
    expect(m.ajustesAbiertos, 1);
    expect(m.avisosPedidos, isEmpty);
    expect(find.text(t.avisoSinPermiso), findsOneWidget);

    m.permisoAvisos = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await asentar(tester);
    expect(find.text(t.avisoSinPermiso), findsNothing);
  });

  testWidgets('al encenderlo sin permiso lo pide; con él, no', (tester) async {
    final m = Montaje();
    m.api.avisoDado = const AvisoDiario(activo: false);
    await _abrir(tester, montaje: m);
    final t = await textos();
    // Apagado no hay nada que avisar.
    expect(find.text(t.avisoSinPermiso), findsNothing);

    await tester.tap(_interruptor);
    await asentar(tester);
    expect(m.avisosPedidos, [7]);
    expect(m.api.avisosGuardados.single.activo, isTrue);

    await tester.tap(_interruptor);
    await asentar(tester);
    await tester.tap(_interruptor);
    await asentar(tester);
    expect(m.avisosPedidos, [7], reason: 'ya lo tiene');
  });

  testWidgets('al encenderlo no salta solo a los ajustes del móvil', (
    tester,
  ) async {
    final m = Montaje()..ajustesBloqueados = true;
    m.api.avisoDado = const AvisoDiario(activo: false);
    await _abrir(tester, montaje: m);
    final t = await textos();

    await tester.tap(_interruptor);
    await asentar(tester);
    expect(m.ajustesAbiertos, 0);
    expect(find.text(t.avisoSinPermiso), findsOneWidget);
  });

  testWidgets('apagarlo guarda activo false con la hora y esconde la hora', (
    tester,
  ) async {
    final m = Montaje();
    m.api.avisoDado = const AvisoDiario(activo: true, hora: '08:30');
    await _abrir(tester, montaje: m);

    await tester.tap(_interruptor);
    await asentar(tester);

    expect(m.api.avisosGuardados, hasLength(1));
    expect(m.api.avisosGuardados.single.activo, isFalse);
    expect(m.api.avisosGuardados.single.hora, '08:30');
    expect(find.byKey(const ValueKey('aviso_hora')), findsNothing);
  });

  testWidgets('elegir las 9:05 guarda 09:05', (tester) async {
    final m = Montaje();
    // De mañana: el reloj de 12 horas se queda en AM al escribir.
    m.api.avisoDado = const AvisoDiario(activo: true, hora: '07:00');
    await _abrir(tester, montaje: m);

    await tester.tap(find.byKey(const ValueKey('aviso_hora')));
    await asentar(tester);
    // Del reloj al modo de escribir.
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await asentar(tester);
    final campos = find.byType(TextField);
    await tester.enterText(campos.at(0), '9');
    await tester.enterText(campos.at(1), '05');
    await tester.pump();
    // El último botón del diálogo es el de aceptar.
    await tester.tap(
      find
          .descendant(
            of: find.byType(Dialog),
            matching: find.byType(TextButton),
          )
          .last,
    );
    await asentar(tester);

    expect(m.api.avisosGuardados.single.hora, '09:05');
    expect(m.api.avisosGuardados.single.activo, isTrue);
  });

  testWidgets('cancelar el reloj no guarda', (tester) async {
    final m = await _abrir(tester);

    await tester.tap(find.byKey(const ValueKey('aviso_hora')));
    await asentar(tester);
    await tester.tap(find.text('Cancelar'));
    await asentar(tester);

    expect(m.api.avisosGuardados, isEmpty);
  });

  testWidgets('si falla al guardar vuelve a lo de antes y avisa', (
    tester,
  ) async {
    final m = Montaje();
    m.api.errores['guardarAviso'] = sinRed;
    await _abrir(tester, montaje: m);

    await tester.tap(_interruptor);
    await asentar(tester);

    // El texto lo elige el core según el error; aquí basta con que avise.
    expect(tester.widget<Switch>(_interruptor).value, isTrue);
    expect(find.byKey(const ValueKey('aviso_hora')), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('mientras guarda, no se puede tocar: un solo guardado', (
    tester,
  ) async {
    final api = _ApiLenta();
    final m = Montaje(api: api);
    await _abrir(tester, montaje: m);

    await tester.tap(_interruptor);
    await tester.pump();
    expect(tester.widget<Switch>(_interruptor).onChanged, isNull);
    await tester.tap(_interruptor, warnIfMissed: false);
    await tester.pump();

    api.suelta.complete();
    await asentar(tester);

    expect(api.avisosGuardados, hasLength(1));
  });

  testWidgets('si no carga, lo dice y Reintentar lo arregla', (tester) async {
    final m = Montaje();
    m.api.errores['aviso'] = sinRed;
    await _abrir(tester, montaje: m);
    final t = await textos();

    expect(find.text(t.avisoNoCarga), findsOneWidget);

    m.api.errores.remove('aviso');
    await tester.tap(find.byKey(const ValueKey('aviso_reintentar')));
    await asentar(tester);

    expect(find.text(t.avisoNoCarga), findsNothing);
    expect(_interruptor, findsOneWidget);
  });
}
