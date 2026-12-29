import 'dart:async';

import 'package:conocimiento_app_mobile/models/lectura.dart';
import 'package:conocimiento_app_mobile/models/pestana.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/premio.dart';
import 'package:conocimiento_app_mobile/models/racha.dart';
import 'package:conocimiento_app_mobile/models/reto.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/ajustes_lectura.dart';
import 'package:conocimiento_app_mobile/services/analytics_conocimiento.dart';
import 'package:conocimiento_app_mobile/services/api_conocimiento.dart';
import 'package:conocimiento_app_mobile/widgets/hoja_lectura.dart';
import 'package:conocimiento_app_mobile/services/entrada.dart';
import 'package:conocimiento_app_mobile/theme/papel.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:conocimiento_app_mobile/widgets/barra_segmentos.dart';
import 'package:conocimiento_app_mobile/widgets/con_mas.dart';
import 'package:conocimiento_app_mobile/widgets/error_carga.dart';
import 'package:conocimiento_app_mobile/widgets/opcion_respuesta.dart';
import 'package:conocimiento_app_mobile/widgets/visual_pildora.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

Finder clave(String k) => find.byKey(ValueKey(k));

/// El botón principal de una tarjeta, con ese texto.
Finder boton(String texto) =>
    find.descendant(of: clave('pildora_siguiente'), matching: find.text(texto));

Future<Montaje> abrir(
  WidgetTester tester, {
  PildoraCompleta? pildora,
  void Function(Montaje m)? antes,
}) async {
  final m = Montaje();
  m.api.pildorasDadas = {3: pildora ?? pildoraPrueba(visualSvg: svgPrueba)};
  antes?.call(m);
  await tester.pumpWidget(m.app(const PildoraScreen(pildoraId: 3)));
  await asentar(tester);
  return m;
}

Future<void> hastaElFinal(WidgetTester tester) async {
  while (clave('pildora_siguiente').evaluate().isNotEmpty) {
    await tester.tap(clave('pildora_siguiente'));
    await asentar(tester);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('la portada lleva el gancho, el título, la rama, los autores y '
      'la frase de Nori', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    await abrir(tester);
    expect(find.text(resumenPrueba().gancho), findsOneWidget);
    expect(find.text('Por qué bostezan las farolas'), findsOneWidget);
    expect(find.text('${ramaPrueba.nombre} · 2 min'), findsOneWidget);
    expect(
      find.text('Ana Miga, Bruno Harina y Carla Levadura'),
      findsOneWidget,
    );
    expect(find.textContaining('He bostezado yo'), findsOneWidget);
    expect(find.byType(MascotaAnimadaViva), findsOneWidget);
    expect(find.text('Empezar'), findsOneWidget);
    expect(clave('pildora_anterior'), findsNothing);
    expect(clave('pildora_progreso'), findsNothing);
  });

  testWidgets('sin apertura, el gancho sale igual y Nori no', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    final p = pildoraPrueba();
    await abrir(
      tester,
      pildora: PildoraCompleta(
        resumen: p.resumen,
        tarjetas: p.tarjetas.skip(1).toList(),
      ),
    );
    expect(find.text(resumenPrueba().gancho), findsOneWidget);
    expect(find.byType(MascotaAnimadaViva), findsNothing);
  });

  testWidgets('las tarjetas, en orden, con la barra; deslizar también pasa', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    await abrir(tester);
    await tester.tap(clave('pildora_siguiente'));
    await asentar(tester);
    BarraSegmentos barra() => tester.widget(clave('pildora_progreso'));
    expect((barra().hechos, barra().total), (2, 5));
    expect(find.text('Ana Miga'), findsOneWidget);
    expect(find.text('Una farola no hace verano'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await asentar(tester);
    expect(find.text('Pídele poco a la luz'), findsOneWidget);
    expect(find.byType(VisualPildora), findsOneWidget);
    // El dibujo, entre el titular y el texto.
    final titular = tester.getBottomLeft(find.text('Pídele poco a la luz')).dy;
    final dibujo = tester.getRect(find.byType(VisualPildora));
    final cuerpo = tester.getTopLeft(find.textContaining('Cuanto menos')).dy;
    expect(dibujo.top, greaterThanOrEqualTo(titular));
    expect(cuerpo, greaterThanOrEqualTo(dibujo.bottom));
    expect(dibujo.height, lessThanOrEqualTo(420));
    await tester.tap(clave('pildora_siguiente'));
    await asentar(tester);
    expect(find.text('Quédate con esto'), findsOneWidget);
    expect(find.text('Pruébalo hoy'), findsOneWidget);
    expect(find.textContaining('Apaga una luz'), findsOneWidget);
    expect(find.textContaining('Cómo aplicarlo'), findsNothing);
    expect(clave('pildora_fuentes'), findsOneWidget);
    expect(clave('pildora_compartir'), findsOneWidget);
    await tester.tap(clave('pildora_anterior'));
    await asentar(tester);
    expect(find.text('Pídele poco a la luz'), findsOneWidget);
    await hastaElFinal(tester);
    expect(find.textContaining('a dormir'), findsOneWidget);
    expect(clave('pildora_terminar'), findsOneWidget);
  });

  testWidgets('lo que cuenta de sus fuentes sale en «De dónde sale», y no con '
      'la idea', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    final p = pildoraPrueba();
    await abrir(
      tester,
      pildora: PildoraCompleta(
        resumen: p.resumen,
        fuentes: p.fuentes,
        tarjetas: [
          p.tarjetas.first,
          const Tarjeta(
            orden: 2,
            tipo: TipoTarjeta.ultima,
            texto:
                'Duerme más.\n\n**De dónde sale:** De *La farola tranquila*.'
                '\n\nOjo: la farola es inventada.',
          ),
        ],
      ),
    );
    await tester.tap(clave('pildora_fuentes'));
    await asentar(tester);
    expect(find.textContaining('la farola es inventada'), findsOneWidget);
    expect(find.text('La farola tranquila'), findsOneWidget);
    await tester.tapAt(const Offset(195, 20));
    await asentar(tester);
    await tester.tap(clave('pildora_siguiente'));
    await asentar(tester);
    expect(find.text('Duerme más.'), findsOneWidget);
    expect(find.textContaining('la farola es inventada'), findsNothing);
    await tester.tap(clave('pildora_fuentes'));
    await asentar(tester);
    expect(find.textContaining('la farola es inventada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('una tarjeta de un tipo desconocido se salta', (tester) async {
    pantalla(tester);
    final p = pildoraPrueba();
    await abrir(
      tester,
      pildora: PildoraCompleta(
        resumen: p.resumen,
        tarjetas: [
          p.tarjetas.first,
          Tarjeta.fromJson(const {
            'orden': 2,
            'tipo': 'OTRA_COSA',
            'texto': '¿Y tú?',
          }),
          ...p.tarjetas.skip(1),
        ],
      ),
    );
    await tester.tap(clave('pildora_siguiente'));
    await asentar(tester);
    expect(find.textContaining('¿Y tú?'), findsNothing);
    expect(find.text('Una farola no hace verano'), findsOneWidget);
    expect(tester.widget<BarraSegmentos>(clave('pildora_progreso')).total, 5);
  });

  group('¿Tú qué crees?', () {
    const preg =
        '¿Sales igual si se apagan las farolas?\n\n- Bastante | Ana Miga\n'
        '- Un poco, si llevo linterna';

    Future<Montaje> conPregunta(WidgetTester tester, [String texto = preg]) =>
        abrir(tester, pildora: pildoraPrueba(pregunta: texto));

    /// Hasta la tarjeta final (la idea), que no es la última: detrás va Nori.
    Future<void> alFinal(WidgetTester tester) async {
      await hastaElFinal(tester);
      await tester.tap(clave('pildora_anterior'));
      await asentar(tester);
      expect(find.text('Quédate con esto'), findsOneWidget);
    }

    testWidgets('sale detrás de la portada, cuenta y no marca nada', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await conPregunta(tester);
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      expect(find.text('¿Sales igual si se apagan las farolas?'), findsOne);
      expect(find.text('Una farola no hace verano'), findsNothing);
      final barra = tester.widget<BarraSegmentos>(clave('pildora_progreso'));
      expect((barra.hechos, barra.total), (2, 6));
      // Un solo botón, y dice lo que hace sin haber elegido.
      expect(boton('Saltar'), findsOneWidget);
      expect(find.text('Saltar'), findsOneWidget);
      expect(find.text('Vamos a verlo'), findsNothing);
      final textos = [
        for (final o in tester.widgetList<OpcionRespuesta>(
          find.byType(OpcionRespuesta),
        ))
          o.texto,
      ];
      expect(textos, ['Bastante', 'Un poco, si llevo linterna']);
      for (final o in tester.widgetList<OpcionRespuesta>(
        find.byType(OpcionRespuesta),
      )) {
        expect(o.estado, EstadoOpcion.normal);
      }
      // Seguir sin elegir vale.
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      expect(find.text('Una farola no hace verano'), findsOneWidget);
    });

    testWidgets('elegir la que tiene autor y llegar a la final', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await conPregunta(tester);
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      await tester.tap(clave('pregunta_opcion_0'));
      await asentar(tester);
      await alFinal(tester);
      expect(find.text('Al empezar pensabas como Ana Miga'), findsOneWidget);
      expect(find.text('«Bastante». ¿Y ahora?'), findsOneWidget);
      expect(
        find.text('Firme. Yo he cambiado de idea tres veces mientras leías.'),
        findsNothing,
      );
      await tester.tap(clave('sigo_no'));
      await asentar(tester);
      expect(
        find.text('Cambiar de idea leyendo: para esto estamos.'),
        findsOneWidget,
      );
    });

    testWidgets('elegir la que no tiene autor: sin «como»', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      await conPregunta(tester);
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      await tester.tap(clave('pregunta_opcion_1'));
      await asentar(tester);
      await alFinal(tester);
      expect(find.text('Al empezar pensabas'), findsOneWidget);
      expect(find.textContaining('pensabas como'), findsNothing);
      await tester.tap(clave('sigo_si'));
      await asentar(tester);
      expect(
        find.text('Firme. Yo he cambiado de idea tres veces mientras leías.'),
        findsOneWidget,
      );
    });

    testWidgets('el botón dice «Saltar» hasta que se elige, y es el mismo: ni '
        'el foco ni TalkBack lo pierden', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final lector = tester.ensureSemantics();
      await conPregunta(tester);
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      final foco = Focus.of(tester.element(find.text('Saltar')))
        ..requestFocus();
      await tester.pump();
      await tester.pump();
      final nodo = tester.getSemantics(clave('pildora_siguiente'));
      expect(
        nodo,
        isSemantics(
          label: 'Saltar',
          isButton: true,
          isEnabled: true,
          isFocused: true,
          hasTapAction: true,
        ),
      );

      // Con el lector, sin tocar la pantalla: el foco se queda donde estaba.
      tester.semantics.tap(
        find.semantics.byLabel(RegExp('Un poco, si llevo linterna')),
      );
      await asentar(tester);
      expect(boton('Vamos a verlo'), findsOneWidget);
      expect(find.text('Saltar'), findsNothing);
      expect(foco.hasFocus, isTrue);
      final despues = tester.getSemantics(clave('pildora_siguiente'));
      expect(despues.id, nodo.id);
      expect(
        despues,
        isSemantics(
          label: 'Vamos a verlo',
          isButton: true,
          isFocused: true,
          hasTapAction: true,
        ),
      );
      lector.dispose();
    });

    testWidgets('seguir sin elegir: nada al final', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      await conPregunta(tester);
      await alFinal(tester);
      expect(clave('sigo_si'), findsNothing);
    });

    testWidgets('volver atrás y cambiar manda lo último, sin marcar', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await conPregunta(tester);
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      await tester.tap(clave('pregunta_opcion_0'));
      await asentar(tester);
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      await alFinal(tester);
      await tester.tap(clave('sigo_si'));
      await asentar(tester);
      while (find
          .text('¿Sales igual si se apagan las farolas?')
          .evaluate()
          .isEmpty) {
        await tester.tap(clave('pildora_anterior'));
        await asentar(tester);
      }
      await tester.tap(clave('pregunta_opcion_1'));
      await asentar(tester);
      await alFinal(tester);
      expect(find.text('«Un poco, si llevo linterna». ¿Y ahora?'), findsOne);
      expect(
        find.text('Firme. Yo he cambiado de idea tres veces mientras leías.'),
        findsNothing,
      );
    });

    testWidgets('terminar manda una lectura sin rastro de la pregunta', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await conPregunta(tester);
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      await tester.tap(clave('pregunta_opcion_0'));
      await asentar(tester);
      await alFinal(tester);
      await tester.tap(clave('sigo_no'));
      await asentar(tester);
      await hastaElFinal(tester);
      await tester.tap(clave('pildora_terminar'));
      await asentar(tester);
      expect(m.api.lecturas, hasLength(1));
      expect(m.api.lecturas.single.toJson().keys.toSet(), {
        'clave',
        'pildoraId',
        'leidaUtc',
      });
      await tester.pumpWidget(const SizedBox());
      final sin = await abrir(tester);
      await hastaElFinal(tester);
      await tester.tap(clave('pildora_terminar'));
      await asentar(tester);
      expect(m.api.llamadas, sin.api.llamadas);
    });

    testWidgets('con una sola opción se salta y no cuenta', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      await conPregunta(tester, '¿Sí?\n- Única');
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      expect(find.text('Una farola no hace verano'), findsOneWidget);
      expect(tester.widget<BarraSegmentos>(clave('pildora_progreso')).total, 5);
    });

    for (final id in identidadesPrueba) {
      for (final letra in [1.0, 2.0]) {
        testWidgets('entera, a 320, en $id con letra x$letra', (tester) async {
          pantalla(tester, identidad: id, letra: letra);
          final larga = 'x' * 120;
          await conPregunta(
            tester,
            '¿Sales igual si se apagan las farolas?\n- $larga | Ana Miga\n'
            '- $larga\n- $larga\n- $larga | Bruno Harina',
          );
          await tester.tap(clave('pildora_siguiente'));
          await asentar(tester);
          expect(boton('Saltar'), findsOneWidget);
          await tester.ensureVisible(clave('pregunta_opcion_0'));
          // Por un lado: en el centro puede quedar el botón «Seguir leyendo».
          await tester.tapAt(
            tester.getTopLeft(clave('pregunta_opcion_0')) + const Offset(16, 8),
          );
          await asentar(tester);
          await alFinal(tester);
          expect(clave('sigo_si'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  testWidgets('terminar envía una lectura, aunque se toque dos veces', (
    tester,
  ) async {
    pantalla(tester);
    final m = await abrir(tester);
    await hastaElFinal(tester);
    await tester.tap(clave('pildora_terminar'));
    await tester.tap(clave('pildora_terminar'));
    await asentar(tester);
    final l = m.api.lecturas.single;
    expect((l.clave, l.pildoraId, l.leidaUtc), ('clave-1', 3, m.ahora));
    expect(find.byType(LineaGanado), findsOneWidget);
    expect(m.servicios.cambios.value, 1);
  });

  testWidgets('un envío fallido se reintenta con la misma petición', (
    tester,
  ) async {
    pantalla(tester);
    final m = await abrir(
      tester,
      antes: (m) {
        // El móvil no puede guardarla: va directa.
        m.almacen.escrituraDevuelve = false;
        m.api.envios.addAll([
          const LecturaFallida(sinRed),
          const LecturaAceptada(
            ResultadoLectura(premio: Premio(monedas: 5, logros: ['L1'])),
            nueva: true,
          ),
        ]);
      },
    );
    await hastaElFinal(tester);
    final hora = m.ahora;
    await tester.tap(clave('pildora_terminar'));
    await asentar(tester);
    m.ahora = hora.add(const Duration(hours: 1));
    await tester.ensureVisible(clave('pildora_reintentar'));
    await tester.tap(clave('pildora_reintentar'));
    await asentar(tester);
    expect(m.api.lecturas.map((l) => (l.clave, l.leidaUtc)), [
      ('clave-1', hora),
      ('clave-1', hora),
    ]);
    expect(m.servicios.cambios.value, 1);
    expect(m.celebrados, ['L1']);
  });

  testWidgets('sin red al terminar se guarda, sin reto', (tester) async {
    pantalla(tester);
    final m = await abrir(
      tester,
      pildora: pildoraPrueba(retoInmediato: retoPrueba()),
      antes: (m) {
        m.api.envios.addAll([const LecturaFallida(sinRed)]);
      },
    );
    await hastaElFinal(tester);
    await tester.tap(clave('pildora_terminar'));
    await asentar(tester);
    expect(find.text('Leída está. Me la guardo'), findsOneWidget);
    expect(clave('fin_otra'), findsOneWidget);
    expect(m.cola.pendientes.value.single.clave, 'clave-1');
    expect(m.servicios.cambios.value, 0);
  });

  testWidgets('guardar, compartir y las fuentes', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = await abrir(tester);
    m.api.errores['guardar'] = sinRed;
    await tester.tap(clave('pildora_guardar'));
    await asentar(tester);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byTooltip('Guardar'), findsOneWidget);
    m.api.errores.clear();
    await tester.tap(clave('pildora_guardar'));
    await asentar(tester);
    expect(find.byTooltip('Quitar de Guardadas'), findsOneWidget);
    expect(m.api.llamadas.last, 'guardar 3 true');
    await tester.tap(clave('pildora_compartir'));
    expect(m.compartidos.single, contains('Por qué bostezan'));
    expect(m.compartidos.single, contains('Norday Conocimiento'));
    await tester.tap(clave('pildora_fuentes'));
    await asentar(tester);
    expect(find.text('La farola tranquila'), findsOneWidget);
    expect(find.text('Ana Miga · 2019'), findsOneWidget);
  });

  testWidgets('un dibujo roto no tumba la tarjeta', (tester) async {
    pantalla(tester);
    await abrir(tester, pildora: pildoraPrueba(visualSvg: 'no soy un svg'));
    await tester.tap(clave('pildora_siguiente'));
    await asentar(tester);
    await tester.tap(clave('pildora_siguiente'));
    await asentar(tester);
    expect(find.text('Pídele poco a la luz'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('los colores del dibujo son los del papel de la identidad', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    await abrir(tester);
    await tester.tap(clave('pildora_siguiente'));
    await asentar(tester);
    await tester.tap(clave('pildora_siguiente'));
    await asentar(tester);
    final v = tester.widget<VisualPildora>(find.byType(VisualPildora));
    final svg = colorearSvg(v.svg, v.colores).toLowerCase();
    expect(svg, isNot(contains('#d9663f')));
    expect(svg, contains('currentcolor'));
    // Antes era el texto de la identidad (`tokens`); ahora, el del papel.
    final contexto = tester.element(find.byType(VisualPildora));
    expect(v.colores.texto, tintas(contexto).text);
    expect(v.colores.texto, isNot(tokens(contexto).text));
  });

  testWidgets('el freno lleva a la bandeja y, al volver, se pide otra vez', (
    tester,
  ) async {
    pantalla(tester, tamano: const Size(390, 844));
    final freno = errorApi(
      MotivoError.bandejaLlena,
      pendientes: 6,
      limite: 5,
      faltan: 2,
    );
    final m = await abrir(
      tester,
      antes: (m) => m.api.errores['pildora'] = freno,
    );
    expect(
      find.textContaining('Contesta 2 y te abro la siguiente'),
      findsOneWidget,
    );
    // Vacía la bandeja y, a la vuelta, sigue el freno con cifras nuevas.
    m.api.errores['pildora'] = errorApi(MotivoError.bandejaLlena, faltan: 1);
    await tester.tap(clave('freno_responder'));
    await asentar(tester);
    expect(find.text('Tus retos'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await asentar(tester);
    expect(m.api.llamadas.where((c) => c == 'pildora 3'), hasLength(2));
    expect(find.textContaining('Contesta uno y te abro'), findsOneWidget);
    // Ya se puede: al volver se abre sola.
    await tester.tap(clave('freno_responder'));
    await asentar(tester);
    m.api.errores.clear();
    await tester.tap(find.byType(BackButton));
    await asentar(tester);
    expect(find.text('Empezar'), findsOneWidget);
    expect(clave('freno_responder'), findsNothing);
  });

  testWidgets('en el freno, Volver cierra la píldora', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    final m = Montaje();
    m.api.errores['pildora'] = errorApi(MotivoError.bandejaLlena, faltan: 2);
    await tester.pumpWidget(
      m.app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => abrirPildora(context, 3),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await asentar(tester);
    await tester.tap(clave('freno_volver'));
    await asentar(tester);
    expect(find.text('abrir'), findsOneWidget);
    expect(clave('freno_volver'), findsNothing);
  });

  testWidgets('cerrada por nivel o sin red', (tester) async {
    pantalla(tester, tamano: const Size(390, 844));
    for (final (error, texto) in [
      (errorApi(MotivoError.nivelCerrado), 'Esta aún no te ha salido'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await abrir(tester, antes: (m) => m.api.errores['pildora'] = error);
      expect(find.text(texto), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox());
    final m = await abrir(
      tester,
      antes: (m) => m.api.errores['pildora'] = sinRed,
    );
    expect(find.byType(ErrorCarga), findsOneWidget);
    m.api.errores.clear();
    await tester.tap(find.text('Reintentar'));
    await asentar(tester);
    expect(find.text('Empezar'), findsOneWidget);
  });

  group('el reto y el fin', () {
    LecturaAceptada conRacha(int? dias) => LecturaAceptada(
      ResultadoLectura(
        premio: const Premio(monedas: 5, xp: 1),
        diasRetos: const [1, 7],
        racha: dias == null ? null : Racha(dias: dias),
      ),
      nueva: true,
    );
    Future<void> tocar(WidgetTester tester, String k) async {
      await tester.ensureVisible(clave(k));
      await tester.tap(clave(k));
      await asentar(tester);
    }

    testWidgets('contestarlo lleva al fin: lo ganado sumado, cuándo vuelve y '
        'otra', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      // Otro día y con el permiso ya dado: sin tarjeta, y al salir, una sola
      // pregunta (la identidad).
      SharedPreferences.setMockInitialValues({
        '${clavePrimeraLectura}7': '2026-11-17',
      });
      final m = await abrir(
        tester,
        pildora: pildoraPrueba(retoInmediato: retoPrueba()),
        antes: (m) {
          m.permisoAvisos = true;
          m.api.envios.add(conRacha(1));
        },
      );
      await hastaElFinal(tester);
      expect(find.text('Vamos con el reto'), findsOneWidget);
      await tocar(tester, 'pildora_terminar');
      expect(find.text('El reto'), findsOneWidget);
      await tocar(tester, 'reto_opcion_1');
      await tocar(tester, 'reto_comprobar');
      await tocar(tester, 'reto_continuar');
      expect(find.text('Hecha. Y no se te ha caído nada'), findsOneWidget);
      final ganado = tester.widget<LineaGanado>(find.byType(LineaGanado));
      expect((ganado.monedas, ganado.xp), (10, 2));
      expect(find.text('Para que no se te olvide'), findsOneWidget);
      expect(find.text('mañana'), findsOneWidget);
      expect(find.text('dentro de 7 días'), findsOneWidget);
      // Aún no se ha preguntado nada: primero, lo ganado.
      expect(m.preguntasComoNosConociste, 0);
      await tocar(tester, 'fin_otra');
      expect(m.identidadesOfrecidas, [7]);
      expect(m.preguntasComoNosConociste, 0);
      expect(m.servicios.pestanaPedida.value, PestanaConocimiento.match);
      expect(find.byType(PildoraScreen), findsNothing);
    });

    testWidgets('dejarlo: pegado, sin contestar y sin preguntas de entrada', (
      tester,
    ) async {
      pantalla(tester);
      final m = await abrir(
        tester,
        pildora: pildoraPrueba(retoInmediato: retoPrueba()),
      );
      await hastaElFinal(tester);
      await tocar(tester, 'pildora_terminar');
      await tocar(tester, 'reto_dejarlo');
      expect(find.text('El reto se queda aquí'), findsOneWidget);
      expect(m.api.respuestas, isEmpty);
      await tocar(tester, 'fin_biblioteca');
      expect(m.preguntasComoNosConociste, 0);
      expect(m.servicios.pestanaPedida.value, PestanaConocimiento.biblioteca);
      expect(find.byType(PildoraScreen), findsNothing);
    });

    group('cómo va su subtema', () {
      Future<Montaje> acabar(WidgetTester tester, ResultadoLectura r) async {
        pantalla(tester, tamano: const Size(390, 844));
        final m = await abrir(
          tester,
          antes: (m) {
            m.permisoAvisos = true;
            m.api.envios.add(LecturaAceptada(r, nueva: true));
          },
        );
        await hastaElFinal(tester);
        await tocar(tester, 'pildora_terminar');
        return m;
      }

      testWidgets('la cuenta, la medalla ganada y si salen nuevas', (
        tester,
      ) async {
        await acabar(
          tester,
          const ResultadoLectura(
            subtema: subtemaPrueba,
            medallas: [2],
            hanSalido: true,
          ),
        );
        expect(find.text('Farolas 3/12'), findsOneWidget);
        expect(
          tester.widget<MedallaLogro>(clave('fin_medalla_2')).medalla,
          Medalla.plata,
        );
        expect(find.text('Medalla de plata'), findsOneWidget);
        expect(
          find.text('Han salido píldoras nuevas de Farolas'),
          findsOneWidget,
        );
      });

      testWidgets('con dos días o más, la racha; con uno, nada', (
        tester,
      ) async {
        await acabar(tester, const ResultadoLectura(racha: Racha(dias: 3)));
        expect(find.text('3 días seguidos'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await acabar(tester, const ResultadoLectura(racha: Racha(dias: 1)));
        expect(clave('fin_otra'), findsOneWidget);
        expect(clave('fin_racha'), findsNothing);
      });

      testWidgets('tocar la medalla ganada abre Logros en ella, y se celebra '
          'una sola vez', (tester) async {
        final m = await acabar(
          tester,
          const ResultadoLectura(
            premio: Premio(logros: ['CONO_SUBTEMA_4_PLATA']),
            subtema: subtemaPrueba,
            medallas: [2],
            logrosMedallas: ['CONO_SUBTEMA_4_PLATA'],
          ),
        );
        expect(m.celebrados, ['CONO_SUBTEMA_4_PLATA']);

        await tocar(tester, 'fin_ver_medalla_2');
        final logros = tester.widget<LogrosScreen>(find.byType(LogrosScreen));
        expect((logros.usuarioId, logros.irA), (7, 'CONO_SUBTEMA_4_PLATA'));

        nordayNavigatorKey.currentState!.pop();
        await asentar(tester);
        expect(clave('fin_otra'), findsOneWidget);
        expect(m.celebrados, ['CONO_SUBTEMA_4_PLATA']);
      });

      testWidgets('sin el código de su logro, la medalla no se toca', (
        tester,
      ) async {
        await acabar(
          tester,
          const ResultadoLectura(subtema: subtemaPrueba, medallas: [2]),
        );
        expect(
          tester.widget<InkWell>(clave('fin_ver_medalla_2')).onTap,
          isNull,
        );
      });

      testWidgets('sin medalla ni nuevas, solo la cuenta', (tester) async {
        await acabar(tester, const ResultadoLectura(subtema: subtemaPrueba));
        expect(find.text('Farolas 3/12'), findsOneWidget);
        expect(find.byType(MedallaLogro), findsNothing);
        expect(find.textContaining('Han salido'), findsNothing);
      });

      testWidgets('sin retos, leerla ya cuenta para preguntar', (tester) async {
        SharedPreferences.setMockInitialValues({
          '${clavePrimeraLectura}7': '2026-11-17',
        });
        final m = await acabar(tester, const ResultadoLectura());
        await tocar(tester, 'fin_biblioteca');
        expect(m.identidadesOfrecidas, [7]);
        expect(m.servicios.pestanaPedida.value, PestanaConocimiento.biblioteca);
      });

      for (final identidad in identidadesPrueba) {
        for (final letra in [1.0, 2.0]) {
          testWidgets('entero a 320 en $identidad, letra ×$letra', (
            tester,
          ) async {
            pantalla(tester, identidad: identidad, letra: letra);
            await abrir(
              tester,
              antes: (m) {
                m.permisoAvisos = true;
                m.api.envios.add(
                  const LecturaAceptada(
                    ResultadoLectura(
                      premio: Premio(monedas: 5, xp: 1),
                      subtema: subtemaPrueba,
                      medallas: [3, 4],
                      logrosMedallas: ['A', 'B'],
                      hanSalido: true,
                    ),
                    nueva: true,
                  ),
                );
              },
            );
            await hastaElFinal(tester);
            await tocar(tester, 'pildora_terminar');
            expect(tester.takeException(), isNull);
            final marco = Offset.zero & tester.view.physicalSize;
            for (final k in ['fin_otra', 'fin_biblioteca']) {
              final r = tester.getRect(clave(k));
              expect(marco.expandToInclude(r), marco, reason: k);
            }
          });
        }
      }
    });

    group('guardar la cuenta al salir del fin', () {
      /// Hasta el fin con el reto hecho, otro día, con el permiso de avisos
      /// dado (para que solo pueda tocar guardar, la identidad o la encuesta).
      Future<Montaje> finHecho(
        WidgetTester tester, {
        required int? racha,
        bool invitado = true,
        Map<String, Object> prefs = const {},
      }) async {
        pantalla(tester, tamano: const Size(390, 844));
        SharedPreferences.setMockInitialValues({
          '${clavePrimeraLectura}7': '2026-11-17',
          if (invitado) 'proveedorAuth': ApiServiceCore.proveedorInvitado,
          ...prefs,
        });
        final m = Montaje();
        m.permisoAvisos = true;
        m.api.pildorasDadas = {3: pildoraPrueba(retoInmediato: retoPrueba())};
        m.api.envios.add(conRacha(racha));
        await tester.pumpWidget(m.app(const PildoraScreen(pildoraId: 3)));
        await asentar(tester);
        await hastaElFinal(tester);
        await tocar(tester, 'pildora_terminar');
        await tocar(tester, 'reto_opcion_1');
        await tocar(tester, 'reto_comprobar');
        await tocar(tester, 'reto_continuar');
        expect(find.text('Hecha. Y no se te ha caído nada'), findsOneWidget);
        return m;
      }

      Future<List<String>?> guardadoDe(int usuario) async =>
          (await SharedPreferences.getInstance()).getStringList(
            '$claveGuardar$usuario',
          );

      testWidgets('invitado con 3 días: se ofrece con racha_3 y luego va a '
          'Match, sin otra pregunta', (tester) async {
        final m = await finHecho(tester, racha: 3);
        await tocar(tester, 'fin_otra');
        expect(m.guardarOfrecidos, ['racha_3']);
        expect(m.identidadesOfrecidas, isEmpty);
        expect(m.servicios.pestanaPedida.value, PestanaConocimiento.match);
        // Cerrada sin elegir, también queda apuntada, por usuario.
        expect(await guardadoDe(7), contains('3'));
        expect(await guardadoDe(8), isNull);
      });

      testWidgets('con 7 días: racha_7', (tester) async {
        final m = await finHecho(tester, racha: 7);
        await tocar(tester, 'fin_otra');
        expect(m.guardarOfrecidos, ['racha_7']);
        expect(await guardadoDe(7), contains('7'));
        expect(m.servicios.pestanaPedida.value, PestanaConocimiento.match);
      });

      testWidgets('con 7 días y la de 3 sin salir, sale la de 7 y no más', (
        tester,
      ) async {
        final m = await finHecho(tester, racha: 8);
        await tocar(tester, 'fin_otra');
        expect(m.guardarOfrecidos, ['racha_7']);
      });

      testWidgets('con cuenta, no se ofrece y se sigue con lo de siempre', (
        tester,
      ) async {
        final m = await finHecho(tester, racha: 3, invitado: false);
        await tocar(tester, 'fin_otra');
        expect(m.guardarOfrecidos, isEmpty);
        expect(m.identidadesOfrecidas, [7]);
        expect(m.servicios.pestanaPedida.value, PestanaConocimiento.match);
      });

      testWidgets('con 2 días, todavía no', (tester) async {
        final m = await finHecho(tester, racha: 2);
        await tocar(tester, 'fin_otra');
        expect(m.guardarOfrecidos, isEmpty);
      });

      testWidgets('la segunda salida del mismo día no la repite', (
        tester,
      ) async {
        final m = await finHecho(tester, racha: 3);
        await tocar(tester, 'fin_otra');
        expect(m.guardarOfrecidos, ['racha_3']);
        // Otra píldora con su reto, el mismo día y con la misma racha.
        m.api.pildorasDadas[5] = pildoraPrueba(
          id: 5,
          retoInmediato: retoPrueba(),
        );
        m.api.envios.add(conRacha(3));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(m.app(const PildoraScreen(pildoraId: 5)));
        await asentar(tester);
        await hastaElFinal(tester);
        await tocar(tester, 'pildora_terminar');
        await tocar(tester, 'reto_opcion_1');
        await tocar(tester, 'reto_comprobar');
        await tocar(tester, 'reto_continuar');
        await tocar(tester, 'fin_otra');
        expect(m.guardarOfrecidos, ['racha_3']);
      });

      testWidgets('si el servidor no dice la racha, no se ofrece', (
        tester,
      ) async {
        final m = await finHecho(tester, racha: null);
        await tocar(tester, 'fin_otra');
        expect(m.guardarOfrecidos, isEmpty);
        expect(await guardadoDe(7), isNull);
      });

      testWidgets('tras guardar con otra cuenta, la pantalla ya no está y no '
          'navega ni lanza', (tester) async {
        final m = await finHecho(tester, racha: 3);
        m.resultadoGuardar = ResultadoGuardaANori.guardada;
        m.esperaGuardar = Completer<void>();
        await tester.tap(clave('fin_otra'));
        await asentar(tester);
        expect(m.guardarOfrecidos, ['racha_3']);
        // El core quita todas las pantallas.
        await tester.pumpWidget(const SizedBox());
        m.esperaGuardar!.complete();
        await asentar(tester);
        expect(tester.takeException(), isNull);
        expect(m.servicios.pestanaPedida.value, isNull);
      });
    });

    group('los logros se celebran al llegar al final', () {
      const conLogro = LecturaAceptada(
        ResultadoLectura(premio: Premio(monedas: 5, logros: ['L1'])),
        nueva: true,
      );
      const respuestaConLogro = RespuestaReto(
        acierto: true,
        correcta: 1,
        premio: Premio(monedas: 5, logros: ['L2']),
      );

      Future<Montaje> hastaElReto(WidgetTester tester) async {
        pantalla(tester, tamano: const Size(390, 844));
        final m = await abrir(
          tester,
          pildora: pildoraPrueba(retoInmediato: retoPrueba()),
          antes: (m) {
            m.api.envios.add(conLogro);
            m.api.respuestaDada = respuestaConLogro;
          },
        );
        await hastaElFinal(tester);
        await tocar(tester, 'pildora_terminar');
        return m;
      }

      testWidgets('leer y contestar: nada en el reto ni en la corrección; '
          'juntos al pulsar «Listo»', (tester) async {
        final m = await hastaElReto(tester);
        expect(find.text('El reto'), findsOneWidget);
        expect(m.celebrados, isEmpty);
        await tocar(tester, 'reto_opcion_1');
        await tocar(tester, 'reto_comprobar');
        expect(find.text('Eso es'), findsOneWidget);
        expect(m.celebrados, isEmpty);
        await tocar(tester, 'reto_continuar');
        expect(find.text('Hecha. Y no se te ha caído nada'), findsOneWidget);
        expect(m.celebrados, ['L1', 'L2']);
      });

      testWidgets('cerrar con la X en el reto no pierde lo ganado', (
        tester,
      ) async {
        final m = await hastaElReto(tester);
        expect(m.celebrados, isEmpty);
        await tocar(tester, 'pildora_cerrar');
        expect(find.byType(PildoraScreen), findsNothing);
        expect(m.celebrados, ['L1']);
      });

      testWidgets('dejarlo para luego: lo de la lectura, al llegar al final', (
        tester,
      ) async {
        final m = await hastaElReto(tester);
        await tocar(tester, 'reto_dejarlo');
        expect(find.text('El reto se queda aquí'), findsOneWidget);
        expect(m.celebrados, ['L1']);
      });

      testWidgets('sin reto inmediato: en el final', (tester) async {
        pantalla(tester, tamano: const Size(390, 844));
        final m = await abrir(
          tester,
          antes: (m) {
            m.permisoAvisos = true;
            m.api.envios.add(conLogro);
          },
        );
        await hastaElFinal(tester);
        await tocar(tester, 'pildora_terminar');
        expect(clave('fin_biblioteca'), findsOneWidget);
        expect(m.celebrados, ['L1']);
      });
    });

    testWidgets('leída y sin contestar se abre en el reto, sin otra lectura', (
      tester,
    ) async {
      pantalla(tester);
      final m = await abrir(
        tester,
        pildora: pildoraPrueba(leida: true, retoInmediato: retoPrueba()),
      );
      expect(clave('reto_comprobar'), findsOneWidget);
      expect(m.api.lecturas, isEmpty);
      await tocar(tester, 'pildora_releer');
      expect(find.text('Empezar'), findsOneWidget);
    });

    testWidgets('leída y hecha se abre en la portada; con la lectura '
        'rechazada no hay reto', (tester) async {
      pantalla(tester);
      final m = await abrir(
        tester,
        pildora: pildoraPrueba(leida: true),
        antes: (m) => m.api.envios.addAll([const LecturaRechazada(409, null)]),
      );
      expect(find.text('Empezar'), findsOneWidget);
      await hastaElFinal(tester);
      await tocar(tester, 'pildora_terminar');
      expect(clave('fin_biblioteca'), findsOneWidget);
      expect(find.byType(LineaGanado), findsNothing);
      expect(m.servicios.cambios.value, 0);
    });

    test('diasRetos, tolerante', () {
      List<int> dias(Object? v) =>
          ResultadoLectura.fromJson({'diasRetos': v}).diasRetos;
      expect(dias([1, 7]), [1, 7]);
      expect(dias([1, 'x', null]), [1]);
      expect(dias(null), isEmpty);
      expect(dias('nada'), isEmpty);
    });
  });

  group('los dibujos que se mueven', () {
    final conAnimacion = pildoraPrueba(
      visualSvg: svgPrueba,
      visualAnimado: animacionPrueba,
    );
    Future<void> siguiente(WidgetTester tester) async {
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
    }

    Future<void> alDibujo(WidgetTester tester) async {
      await siguiente(tester);
      await siguiente(tester);
    }

    Finder lottie() => find.byType(Lottie, skipOffstage: false);
    double valor(WidgetTester tester) =>
        tester.widget<Lottie>(lottie()).controller!.value;

    testWidgets('con animación sale un Lottie; sin ella, solo el dibujo', (
      tester,
    ) async {
      pantalla(tester);
      await abrir(tester, pildora: conAnimacion);
      await alDibujo(tester);
      expect(find.byType(Lottie), findsOneWidget);
      expect(clave('visual_pausar'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await abrir(tester);
      await alDibujo(tester);
      expect(find.byType(VisualPildora), findsOneWidget);
      expect(find.byType(Lottie), findsNothing);
      expect(clave('visual_pausar'), findsNothing);
    });

    testWidgets('a medio arrastrar hacia la siguiente se para', (tester) async {
      pantalla(tester);
      await abrir(tester, pildora: conAnimacion);
      await alDibujo(tester);
      final antes = valor(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(valor(tester), isNot(antes));
      final gesto = await tester.startGesture(
        tester.getCenter(find.byType(PageView)),
      );
      for (var i = 0; i < 6; i++) {
        await gesto.moveBy(const Offset(-45, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final parado = valor(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(valor(tester), parado);
      await gesto.up();
      await asentar(tester);
      expect(find.byType(Lottie), findsNothing);
      await tester.tap(clave('pildora_anterior'));
      await asentar(tester);
      final v = valor(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(valor(tester), isNot(v));
    });

    testWidgets('con otra ruta encima no se mueve', (tester) async {
      pantalla(tester);
      await abrir(tester, pildora: conAnimacion);
      await alDibujo(tester);
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await asentar(tester);
      final v = valor(tester);
      await tester.pump(const Duration(milliseconds: 500));
      expect(valor(tester), v);
    });

    testWidgets('la portada se mueve y trae su botón, con el gancho entero', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await abrir(
        tester,
        pildora: pildoraPrueba(
          visualApertura: svgPrueba,
          aperturaAnimada: animacionPrueba,
        ),
      );
      expect(find.byType(Lottie), findsOneWidget);
      expect(find.text('Pausar'), findsOneWidget);
      expect(find.text(resumenPrueba().gancho), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('con el JSON roto sale el dibujo y no pasa nada', (
      tester,
    ) async {
      pantalla(tester);
      await abrir(
        tester,
        pildora: pildoraPrueba(
          visualSvg: svgPrueba,
          visualAnimado: 'esto no es json',
        ),
      );
      await alDibujo(tester);
      expect(find.byType(VisualPildora), findsOneWidget);
      expect(find.byType(Lottie), findsNothing);
      expect(clave('visual_pausar'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  for (final codigo in identidadesPrueba) {
    for (final letra in [1.0, 1.3, 2.0]) {
      testWidgets('entera en $codigo, letra ×$letra, a 320', (tester) async {
        pantalla(tester, identidad: codigo, letra: letra);
        await abrir(
          tester,
          pildora: pildoraPrueba(
            // Las cinco clases de tarjeta: con dibujo, sin él, la pregunta, la
            // final y el cierre de Nori.
            pregunta: '¿Y si apagan las farolas?\n\n- Salgo igual\n- Me quedo',
            visualSvg: svgPrueba,
            visualAnimado: animacionPrueba,
            visualApertura: svgPrueba,
            aperturaAnimada: animacionPrueba,
            retoInmediato: retoPrueba(),
          ),
          antes: (m) {
            // Con el permiso ya dado no hay tarjeta de avisos: el fin con sus
            // botones (la tarjeta se prueba en `avisos_fin_test.dart`).
            m.permisoAvisos = true;
          },
        );
        Future<void> tocar(String k) async {
          expect(tester.takeException(), isNull, reason: 'antes de $k');
          await tester.ensureVisible(clave(k));
          await tester.tap(clave(k));
          await asentar(tester);
        }

        for (var i = 0; i < 5; i++) {
          final boton = tester.getRect(clave('pildora_siguiente'));
          expect(boton.bottom, lessThanOrEqualTo(640));
          await tocar('pildora_siguiente');
        }
        await tocar('pildora_terminar');
        await tocar('reto_opcion_0');
        await tocar('reto_comprobar');
        await tocar('reto_continuar');
        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(clave('fin_biblioteca')).bottom,
          lessThanOrEqualTo(640),
        );
      });
    }
  }

  group('Leer en papel', () {
    // Con la letra de verdad: en Ahem nada de lo que cabe, cabe.
    setUpAll(cargarLiterata);

    /// Palabras sin sentido para llenar una tarjeta; la última, `fin`.
    String palabras(int n) => '${List.filled(n - 1, 'farola').join(' ')} fin';

    PildoraCompleta conTarjeta(int n, {String? svg}) {
      final p = pildoraPrueba();
      return PildoraCompleta(
        resumen: p.resumen,
        tarjetas: [
          p.tarjetas.first,
          Tarjeta(
            orden: 2,
            texto: '### Ana Miga\n## Una tarjeta\n\n${palabras(n)}',
            visualSvg: svg,
          ),
        ],
      );
    }

    ScrollableState scroll(WidgetTester tester) => tester.state(
      find
          .descendant(
            of: find.byType(ConMas),
            matching: find.byType(Scrollable),
          )
          .first,
    );

    bool fondoAnimado(WidgetTester tester) => TickerMode.valuesOf(
      tester.element(find.byType(FondoIdentidad)),
    ).enabled;

    for (final codigo in identidadesPrueba) {
      testWidgets('la tarjeta, en papel liso y el fondo parado; la portada y '
          'el fin, como estaban ($codigo)', (tester) async {
        pantalla(tester, identidad: codigo, tamano: const Size(390, 844));
        await abrir(
          tester,
          pildora: pildoraPrueba(retoInmediato: retoPrueba()),
          antes: (m) => m.permisoAvisos = true,
        );
        expect(find.byType(HojaPapel), findsNothing);
        expect(fondoAnimado(tester), isTrue);
        await tester.tap(clave('pildora_siguiente'));
        await asentar(tester);
        final papel = papelAJuego();
        final hojas = tester.widgetList<HojaPapel>(find.byType(HojaPapel));
        expect(hojas, isNotEmpty);
        for (final h in hojas) {
          expect(h.papel.bg, papel.bg);
        }
        // Sin parpadeo: la página lleva su fondo liso.
        expect(
          find.ancestor(
            of: find.text('Una farola no hace verano'),
            matching: find.byWidgetPredicate(
              (w) => w is ColoredBox && w.color == papel.bg,
            ),
          ),
          findsWidgets,
        );
        expect(fondoAnimado(tester), isFalse);
        // El texto, en el color del papel y no en el de la identidad.
        final titular = tester.widget<Text>(
          find.text('Una farola no hace verano'),
        );
        expect(titular.style?.color, papel.text);
        await hastaElFinal(tester);
        await tester.tap(clave('pildora_terminar'));
        await asentar(tester);
        await tester.tap(clave('reto_opcion_0'));
        await asentar(tester);
        await tester.tap(clave('reto_comprobar'));
        await asentar(tester);
        await tester.tap(clave('reto_continuar'));
        await asentar(tester);
        expect(clave('fin_biblioteca'), findsOneWidget);
        expect(find.byType(HojaPapel), findsNothing);
        expect(fondoAnimado(tester), isTrue);
      });
    }

    testWidgets('dos tarjetas de largo distinto empiezan a la misma altura', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await abrir(tester);
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      // La 2.ª, corta y sin dibujo; la 3.ª, con dibujo.
      final sinDibujo = tester.getTopLeft(find.text('Ana Miga')).dy;
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await asentar(tester);
      final conDibujo = tester.getTopLeft(find.text('Bruno Harina')).dy;
      expect(conDibujo, sinDibujo);
      // La final: la caja de la idea arranca ahí también.
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      final caja =
          tester.getTopLeft(find.text('Quédate con esto')).dy - AppSpacing.lg;
      expect(caja, closeTo(sinDibujo, 0.5));
    });

    testWidgets('la píldora lleva su titular en el color del papel, con '
        'dibujo y sin él', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      await abrir(tester);
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      final papel = papelAJuego();
      Text titular(String t) => tester.widget<Text>(find.text(t));
      expect(titular('Una farola no hace verano').style?.color, papel.text);
      final sin = titular('Una farola no hace verano').style?.fontSize;
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await asentar(tester);
      expect(titular('Pídele poco a la luz').style?.color, papel.text);
      expect(titular('Pídele poco a la luz').style?.fontSize, sin);
    });

    testWidgets('90 palabras con dibujo a 360 × 740: «Seguir leyendo» sale, '
        'baja y al final no está', (tester) async {
      pantalla(tester, tamano: const Size(360, 740));
      await abrir(tester, pildora: conTarjeta(90, svg: svgPrueba));
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      expect(clave('pildora_hay_mas'), findsOneWidget);
      expect(scroll(tester).position.pixels, 0);
      await tester.tap(clave('pildora_hay_mas'));
      await asentar(tester);
      final p = scroll(tester).position;
      expect(p.pixels, greaterThan(0));
      // Baja lo que se lee menos un renglón: no se pierde el hilo.
      expect(p.pixels, lessThan(p.viewportDimension));
      for (
        var i = 0;
        i < 6 && clave('pildora_hay_mas').evaluate().isNotEmpty;
        i++
      ) {
        await tester.tap(clave('pildora_hay_mas'));
        await asentar(tester);
      }
      expect(clave('pildora_hay_mas'), findsNothing);
      expect(p.extentAfter, lessThan(1));
      // Lo último que se lee queda entero, con su respiro.
      final fin = tester.getRect(
        find.textContaining('fin', skipOffstage: false),
      );
      final alturaVisible = tester.getRect(find.byType(ConMas)).bottom;
      expect(fin.bottom, lessThanOrEqualTo(alturaVisible - AppSpacing.md + 1));
    });

    testWidgets('el botón no tapa palabras: va donde el fundido ya es todo '
        'papel', (tester) async {
      pantalla(tester, tamano: const Size(360, 740));
      await abrir(tester, pildora: conTarjeta(90, svg: svgPrueba));
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      final fundido = find.descendant(
        of: find.byType(ConMas),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              (w.decoration is BoxDecoration) &&
              (w.decoration as BoxDecoration).gradient != null,
        ),
      );
      final zona = tester.getRect(fundido);
      final g =
          (tester.widget<DecoratedBox>(fundido).decoration as BoxDecoration)
                  .gradient!
              as LinearGradient;
      final liso = zona.top + zona.height * (g.stops?.last ?? 1);
      expect(g.colors.last, papelAJuego().bg);
      expect(
        tester.getRect(clave('pildora_hay_mas')).top,
        greaterThanOrEqualTo(liso),
      );
    });

    testWidgets('al contestar, el botón de seguir no lo tapa el fundido', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(320, 480), letra: 1.3);
      final m = await abrir(
        tester,
        pildora: pildoraPrueba(retoInmediato: retoPrueba()),
        antes: (m) => m.permisoAvisos = true,
      );
      expect(m.api.respuestas, isEmpty);
      await hastaElFinal(tester);
      await tester.tap(clave('pildora_terminar'));
      await asentar(tester);
      for (final k in ['reto_opcion_1', 'reto_comprobar']) {
        await tester.ensureVisible(clave(k));
        await asentar(tester);
        await tester.tap(clave(k));
        await asentar(tester);
      }
      final p = scroll(tester).position;
      expect(p.maxScrollExtent, greaterThan(0));
      final boton = tester.getRect(clave('reto_continuar'));
      final visor = tester.getRect(find.byType(ConMas));
      expect(boton.bottom, lessThanOrEqualTo(visor.bottom));
      expect(clave('pildora_hay_mas'), findsNothing);
    });

    testWidgets('«Seguir leyendo» tiene su etiqueta', (tester) async {
      pantalla(tester, tamano: const Size(360, 740));
      await abrir(tester, pildora: conTarjeta(90, svg: svgPrueba));
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      expect(find.byTooltip('Seguir leyendo'), findsOneWidget);
      expect(tester.getSize(clave('pildora_hay_mas')), const Size(48, 48));
    });

    testWidgets('una tarjeta corta no lo tiene', (tester) async {
      pantalla(tester, tamano: const Size(360, 740));
      await abrir(tester, pildora: conTarjeta(20));
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      expect(clave('pildora_hay_mas'), findsNothing);
    });

    testWidgets('60 palabras sin dibujo caben enteras a 390 × 844', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await abrir(tester, pildora: conTarjeta(60));
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      expect(clave('pildora_hay_mas'), findsNothing);
      expect(scroll(tester).position.maxScrollExtent, 0);
      // Es la última página: el botón es «Terminar».
      final boton = tester.getRect(clave('pildora_terminar'));
      expect(
        tester.getRect(find.textContaining('fin')).bottom,
        lessThan(boton.top),
      );
    });

    testWidgets('con «reducir movimiento», baja de golpe', (tester) async {
      pantalla(tester, tamano: const Size(360, 740));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await abrir(tester, pildora: conTarjeta(90, svg: svgPrueba));
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      expect(clave('pildora_hay_mas'), findsOneWidget);
      await tester.tap(clave('pildora_hay_mas'));
      // Un solo fotograma, sin esperar a ninguna animación.
      await tester.pump();
      expect(scroll(tester).position.pixels, greaterThan(0));
    });

    testWidgets('con la letra a ×2 el dibujo no se come la tarjeta', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844), letra: 2);
      await abrir(tester, pildora: conTarjeta(40, svg: svgPrueba));
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      final alto = tester.getRect(find.byType(ConMas)).height;
      expect(
        tester.getRect(find.byType(VisualPildora)).height,
        lessThanOrEqualTo(alto * 0.35 + 0.5),
      );
    });
  });

  group('Escuchar', () {
    const url = 'https://ejemplo.test/audio.mp3';
    PildoraCompleta conAudio({Reto? reto}) =>
        pildoraPrueba(audioUrl: url, audioSegundos: 185, retoInmediato: reto);
    Future<void> abrirAudio(WidgetTester tester) async {
      await tester.tap(clave('pildora_escuchar').first);
      await asentar(tester);
    }

    testWidgets('sin audio, o con la url en blanco, no hay botón', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      var m = await abrir(tester);
      expect(clave('pildora_escuchar'), findsNothing);
      expect(m.reproductores, isEmpty);
      await tester.pumpWidget(const SizedBox());
      m = await abrir(tester, pildora: pildoraPrueba(audioUrl: '  '));
      expect(clave('pildora_escuchar'), findsNothing);
      expect(m.reproductores, isEmpty);
    });

    testWidgets('con audio, el botón sale y no hay reproductor hasta tocarlo', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await abrir(tester, pildora: conAudio());
      expect(clave('pildora_escuchar'), findsOneWidget);
      expect(clave('pildora_audio'), findsNothing);
      expect(m.reproductores, isEmpty);
      await abrirAudio(tester);
      expect(clave('pildora_audio'), findsOneWidget);
      expect(m.reproductores.single.llamadas, ['reproducir $url']);
      expect(
        tester.widget<IconButton>(clave('pildora_escuchar').first).onPressed,
        isNull,
      );
    });

    testWidgets('pasar de tarjeta no para el audio, y el botón sigue ahí', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await abrir(tester, pildora: conAudio());
      await abrirAudio(tester);
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
      expect(clave('pildora_escuchar'), findsOneWidget);
      expect(clave('pildora_audio'), findsOneWidget);
      expect(m.reproductores, hasLength(1));
      expect(m.reproductores.single.llamadas, ['reproducir $url']);
    });

    testWidgets('cerrar la barra cierra el reproductor', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await abrir(tester, pildora: conAudio());
      await abrirAudio(tester);
      await tester.tap(clave('escuchar_cerrar'));
      await asentar(tester);
      expect(clave('pildora_audio'), findsNothing);
      expect(m.reproductores.single.llamadas.last, 'cerrar');
    });

    testWidgets('acabar el audio es terminar: una lectura y al fin', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await abrir(tester, pildora: conAudio());
      await abrirAudio(tester);
      m.reproductores.single.acabar();
      await asentar(tester);
      final l = m.api.lecturas.single;
      expect((l.clave, l.pildoraId, l.leidaUtc), ('clave-1', 3, m.ahora));
      expect(find.byType(LineaGanado), findsOneWidget);
      expect(m.servicios.cambios.value, 1);
      expect(clave('pildora_audio'), findsNothing);
      expect(m.reproductores.single.llamadas.last, 'cerrar');
    });

    testWidgets('acabar el audio lleva al reto si lo hay', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await abrir(tester, pildora: conAudio(reto: retoPrueba()));
      await abrirAudio(tester);
      m.reproductores.single.acabar();
      await asentar(tester);
      expect(m.api.lecturas, hasLength(1));
      expect(clave('reto_opcion_0'), findsOneWidget);
      expect(m.reproductores.single.llamadas.last, 'cerrar');
    });

    testWidgets('acabar el audio sin red va a la cola', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await abrir(
        tester,
        pildora: conAudio(),
        antes: (m) {
          m.api.envios.addAll([const LecturaFallida(sinRed)]);
          m.api.errores['hoy'] = sinRed;
        },
      );
      await abrirAudio(tester);
      m.reproductores.single.acabar();
      await asentar(tester);
      expect(find.text('Leída está. Me la guardo'), findsOneWidget);
      expect(m.cola.pendientes.value.single.clave, 'clave-1');
    });

    testWidgets('acabar el audio tras pulsar Terminar no manda otra lectura', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await abrir(tester, pildora: conAudio());
      await abrirAudio(tester);
      await hastaElFinal(tester);
      await tester.tap(clave('pildora_terminar'));
      m.reproductores.single.acabar();
      await asentar(tester);
      expect(m.api.lecturas, hasLength(1));
    });

    testWidgets('al salir de la pantalla, el audio se cierra', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await abrir(tester, pildora: conAudio());
      await abrirAudio(tester);
      await tester.pumpWidget(const SizedBox());
      expect(m.reproductores.single.llamadas.last, 'cerrar');
    });

    for (final identidad in identidadesPrueba) {
      testWidgets('$identidad, letra x2 a 320, con la barra abierta', (
        tester,
      ) async {
        pantalla(tester, identidad: identidad, letra: 2);
        await abrir(tester, pildora: conAudio());
        await abrirAudio(tester);
        expect(tester.takeException(), isNull);
        for (var i = 0; i < 4; i++) {
          expect(
            tester.getRect(clave('pildora_siguiente')).bottom,
            lessThanOrEqualTo(640),
          );
          await tester.tap(clave('pildora_siguiente'));
          await asentar(tester);
          expect(tester.takeException(), isNull);
        }
        expect(
          tester.getRect(clave('pildora_terminar')).bottom,
          lessThanOrEqualTo(640),
        );
      });
    }
  });

  group('«Aa»: cómo lo lees', () {
    const preg =
        '¿Sales igual si se apagan las farolas?\n\n- Bastante\n'
        '- Un poco, si llevo linterna';
    late List<String> eventos;

    setUp(() {
      eventos = [];
      AnalyticsConocimiento.enviarEvento = (nombre, parametros) async {
        eventos.add('$nombre $parametros');
      };
    });
    tearDown(AnalyticsConocimiento.restaurar);

    Future<Montaje> conAjustes(
      WidgetTester tester,
      AjustesLectura a, {
      PildoraCompleta? pildora,
      void Function(Montaje m)? antes,
    }) => abrir(
      tester,
      pildora: pildora,
      antes: (m) {
        m.servicios.lectura.value = a;
        antes?.call(m);
      },
    );

    Future<void> alSiguiente(WidgetTester tester) async {
      await tester.tap(clave('pildora_siguiente'));
      await asentar(tester);
    }

    Future<void> cerrarHoja(WidgetTester tester) async {
      await tester.drag(find.text('Tamaño y fondo'), const Offset(0, 600));
      await asentar(tester);
    }

    double? cuerpoDelAntetitulo(
      WidgetTester tester, [
      String autor = 'Ana Miga',
    ]) => tester.widget<Text>(find.text(autor)).style?.fontSize;

    /// Lo que se ha medido de «Aa» (lo demás, como «empezada», no cuenta).
    List<String> medidos() =>
        eventos.where((e) => e.startsWith('lectura_ajuste')).toList();

    TokensContextuales papelPuesto(WidgetTester tester) =>
        tester.widget<EnPapel>(find.byType(EnPapel).first).papel;

    testWidgets('«Aa» no sale en la portada y sí en las tarjetas', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await abrir(tester);
      expect(clave('lectura_ajustes'), findsNothing);
      await alSiguiente(tester);
      expect(clave('lectura_ajustes'), findsOneWidget);
      expect(find.byTooltip('Tamaño y fondo'), findsOneWidget);
      // Guardar va justo después.
      final aa = tester.getRect(clave('lectura_ajustes'));
      final guardar = tester.getRect(clave('pildora_guardar'));
      expect(aa.right, lessThanOrEqualTo(guardar.left));
    });

    testWidgets('la portada y el fin, como estaban: sin papel', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      await conAjustes(
        tester,
        const AjustesLectura(paso: 4, papel: Papel.oscuro),
        antes: (m) => m.permisoAvisos = true,
      );
      expect(find.byType(EnPapel), findsNothing);
      await hastaElFinal(tester);
      await tester.tap(clave('pildora_terminar'));
      await asentar(tester);
      expect(clave('fin_biblioteca'), findsOneWidget);
      expect(find.byType(EnPapel), findsNothing);
      expect(clave('lectura_ajustes'), findsNothing);
    });

    testWidgets('lo elegido se ve en la tarjeta siguiente, y se sigue en la '
        'misma', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      await abrir(tester);
      await alSiguiente(tester);
      expect(cuerpoDelAntetitulo(tester), 15);
      final antes = papelPuesto(tester);
      await tester.tap(clave('lectura_ajustes'));
      await asentar(tester);
      await tester.tap(find.byKey(HojaLectura.claveMayor));
      await tester.tap(find.byKey(HojaLectura.claveMayor));
      await tester.tap(find.byKey(HojaLectura.clavePapel(Papel.sepia)));
      await asentar(tester);
      // Detrás, mientras se elige: ya cambiado.
      expect(cuerpoDelAntetitulo(tester), closeTo(15 * 27 / 20, 0.01));
      expect(papelPuesto(tester).bg, papelDe(Papel.sepia).bg);
      expect(papelPuesto(tester).bg, isNot(antes.bg));
      await cerrarHoja(tester);
      // La misma tarjeta (la 2.ª de 5); la siguiente, igual.
      expect(
        tester.widget<BarraSegmentos>(clave('pildora_progreso')).hechos,
        2,
      );
      await alSiguiente(tester);
      expect(
        cuerpoDelAntetitulo(tester, 'Bruno Harina'),
        closeTo(15 * 27 / 20, 0.01),
      );
      expect(papelPuesto(tester).bg, papelDe(Papel.sepia).bg);
    });

    testWidgets('el titular, el mayor entre el de hoy y 1,2 veces el cuerpo', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await conAjustes(tester, const AjustesLectura(paso: 4));
      await alSiguiente(tester);
      final grande = tester
          .widget<Text>(find.text('Una farola no hace verano'))
          .style!
          .fontSize!;
      expect(grande, greaterThanOrEqualTo(1.2 * 32));
      await tester.pumpWidget(const SizedBox());
      await conAjustes(tester, const AjustesLectura());
      await alSiguiente(tester);
      final serie = tester
          .widget<Text>(find.text('Una farola no hace verano'))
          .style!
          .fontSize!;
      // De serie, el de siempre: no baja de lo que había.
      expect(serie, lessThan(grande));
      expect(serie, greaterThanOrEqualTo(24));
    });

    testWidgets('el papel y el tamaño valen para el reto', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      await conAjustes(
        tester,
        const AjustesLectura(paso: 4, papel: Papel.claro),
        pildora: pildoraPrueba(leida: true, retoInmediato: retoPrueba()),
      );
      expect(clave('reto_comprobar'), findsOneWidget);
      expect(papelPuesto(tester).bg, papelDe(Papel.claro).bg);
      expect(clave('lectura_ajustes'), findsOneWidget);
      final enunciado = tester
          .widget<Text>(find.text('¿Qué hace una farola cuando nadie la mira?'))
          .style!
          .fontSize!;
      expect(enunciado, greaterThanOrEqualTo(1.2 * 32));
      final opcion = tester
          .widget<Text>(find.text('Bosteza').first)
          .style!
          .fontSize!;
      expect(opcion, closeTo(18 * 1.6, 0.01));
      // Cambiarlo en el reto se ve al momento.
      await tester.tap(clave('lectura_ajustes'));
      await asentar(tester);
      await tester.tap(find.byKey(HojaLectura.clavePapel(Papel.oscuro)));
      await asentar(tester);
      expect(papelPuesto(tester).bg, papelDe(Papel.oscuro).bg);
    });

    testWidgets('al abrir otra píldora sigue igual', (tester) async {
      pantalla(tester, tamano: const Size(390, 844));
      final m = await conAjustes(
        tester,
        const AjustesLectura(paso: 3, papel: Papel.sepia),
      );
      m.api.pildorasDadas[4] = pildoraPrueba(id: 4, visualSvg: svgPrueba);
      await tester.pumpWidget(
        m.app(const PildoraScreen(key: ValueKey('otra'), pildoraId: 4)),
      );
      await asentar(tester);
      await alSiguiente(tester);
      expect(cuerpoDelAntetitulo(tester), closeTo(15 * 27 / 20, 0.01));
      expect(papelPuesto(tester).bg, papelDe(Papel.sepia).bg);
    });

    testWidgets('con la letra grande, el dibujo se queda en 0,35 del alto', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await conAjustes(tester, const AjustesLectura(paso: 4));
      await alSiguiente(tester);
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await asentar(tester);
      expect(find.byType(VisualPildora), findsOneWidget);
      final alto = tester.getSize(find.byType(ConMas)).height;
      expect(
        tester.getSize(find.byType(VisualPildora)).height,
        lessThanOrEqualTo(alto * 0.35 + 0.5),
      );
    });

    testWidgets('con la hoja abierta cambiando, el scroll no se sale', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(360, 740));
      await conAjustes(
        tester,
        const AjustesLectura(paso: 4),
        pildora: PildoraCompleta(
          resumen: pildoraPrueba().resumen,
          tarjetas: [
            pildoraPrueba().tarjetas.first,
            Tarjeta(
              orden: 2,
              texto:
                  '### Ana Miga\n## Una tarjeta\n\n'
                  '${List.filled(90, 'farola').join(' ')} fin',
            ),
          ],
        ),
      );
      await alSiguiente(tester);
      ScrollableState scroll() => tester.state(
        find
            .descendant(
              of: find.byType(ConMas),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      scroll().position.jumpTo(scroll().position.maxScrollExtent);
      await asentar(tester);
      expect(scroll().position.pixels, greaterThan(0));
      await tester.tap(clave('lectura_ajustes'));
      await asentar(tester);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(HojaLectura.claveMenor));
        await asentar(tester);
        final p = scroll().position;
        expect(p.pixels, lessThanOrEqualTo(p.maxScrollExtent + 0.01));
        expect(p.pixels, greaterThanOrEqualTo(0));
      }
      expect(
        tester.widget<BarraSegmentos>(clave('pildora_progreso')).hechos,
        2,
      );
    });

    testWidgets('se mide una vez al cerrar y solo si algo cambia', (
      tester,
    ) async {
      pantalla(tester, tamano: const Size(390, 844));
      await abrir(tester);
      await alSiguiente(tester);
      await tester.tap(clave('lectura_ajustes'));
      await asentar(tester);
      await cerrarHoja(tester);
      expect(medidos(), isEmpty);
      await tester.tap(clave('lectura_ajustes'));
      await asentar(tester);
      await tester.tap(find.byKey(HojaLectura.claveMayor));
      await tester.tap(find.byKey(HojaLectura.clavePapel(Papel.claro)));
      await tester.pump();
      expect(medidos(), isEmpty);
      await cerrarHoja(tester);
      expect(medidos(), ['lectura_ajuste {paso: 2, papel: claro}']);
      await tester.tap(clave('lectura_ajustes'));
      await asentar(tester);
      await cerrarHoja(tester);
      expect(medidos(), hasLength(1));
    });

    testWidgets('320 de ancho: la barra de avance no baja de 80 ni con el '
        'audio', (tester) async {
      pantalla(tester);
      await abrir(
        tester,
        pildora: pildoraPrueba(
          audioUrl: 'https://example.com/prueba.mp3',
          audioSegundos: 60,
        ),
      );
      await alSiguiente(tester);
      expect(clave('pildora_escuchar'), findsOneWidget);
      expect(clave('lectura_ajustes'), findsOneWidget);
      expect(
        tester.getSize(clave('pildora_progreso')).width,
        greaterThanOrEqualTo(80),
      );
    });

    for (final identidad in identidadesPrueba) {
      for (final papel in Papel.values) {
        testWidgets(
          '$identidad, $papel: el paso mayor con la letra del sistema '
          '×2 a 320, las cinco tarjetas y el reto, sin desbordes y todo '
          'se lee bajando',
          (tester) async {
            pantalla(tester, identidad: identidad, letra: 2);
            await conAjustes(
              tester,
              AjustesLectura(paso: 4, papel: papel),
              pildora: pildoraPrueba(
                pregunta: preg,
                visualSvg: svgPrueba,
                retoInmediato: retoPrueba(),
              ),
              antes: (m) => m.api.envios.add(
                const LecturaAceptada(
                  ResultadoLectura(premio: Premio(monedas: 5, xp: 1)),
                  nueva: true,
                ),
              ),
            );
            await alSiguiente(tester);
            // Pregunta, contenido, contenido con dibujo, la idea y Nori.
            for (var i = 0; i < 5; i++) {
              expect(
                tester.takeException(),
                isNull,
                reason: 'tarjeta ${i + 1}',
              );
              final scroll = tester.state<ScrollableState>(
                find
                    .descendant(
                      of: find.byType(ConMas),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              );
              scroll.position.jumpTo(scroll.position.maxScrollExtent);
              await tester.pump();
              final ultimo = find
                  .descendant(
                    of: find.byType(ConMas),
                    matching: find.byType(RichText),
                  )
                  .last;
              expect(
                tester.getRect(ultimo).bottom,
                lessThanOrEqualTo(tester.getRect(find.byType(ConMas)).bottom),
                reason: 'tarjeta ${i + 1}: lo último se ve al bajar',
              );
              if (i < 4) await alSiguiente(tester);
            }
            await tester.tap(clave('pildora_terminar'));
            await asentar(tester);
            expect(clave('reto_comprobar'), findsOneWidget);
            expect(tester.takeException(), isNull);
            final scroll = tester.state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(ConMas),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            );
            scroll.position.jumpTo(scroll.position.maxScrollExtent);
            await tester.pump();
            expect(tester.takeException(), isNull);
            expect(
              tester
                  .getRect(
                    find
                        .descendant(
                          of: find.byType(ConMas),
                          matching: find.byType(RichText),
                        )
                        .last,
                  )
                  .bottom,
              lessThanOrEqualTo(tester.getRect(find.byType(ConMas)).bottom),
            );
          },
        );
      }
    }
  });

  group('para mañana', () {
    testWidgets('al terminar se apunta su idea', (tester) async {
      final m = await abrir(tester);
      await hastaElFinal(tester);
      await tester.tap(clave('pildora_terminar'));
      await asentar(tester);
      expect(m.disco.datos, contains('u7_recuerdo.json'));
    });

    testWidgets('releer una no la apunta', (tester) async {
      final m = await abrir(tester, pildora: pildoraPrueba(leida: true));
      await hastaElFinal(tester);
      await tester.tap(clave('pildora_terminar'));
      await asentar(tester);
      expect(m.disco.datos, isNot(contains('u7_recuerdo.json')));
    });
  });
}
