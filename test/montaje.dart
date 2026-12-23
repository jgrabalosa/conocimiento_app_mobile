import 'dart:async';

import 'package:conocimiento_app_mobile/l10n/app_localizations.dart';
import 'package:conocimiento_app_mobile/services/guardar_nori.dart';
import 'package:conocimiento_app_mobile/services/cola_lecturas.dart';
import 'package:conocimiento_app_mobile/services/copias_movil.dart';
import 'package:conocimiento_app_mobile/services/servicios_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'falsos.dart';

export 'datos_prueba.dart';
export 'falsos.dart';

/// Los servicios de la app, con falsos, y lo que las pantallas les piden
/// apuntado. `usuario` y `ahora` se leen en cada llamada: se pueden cambiar
/// a mitad de un test.
class Montaje {
  Montaje({int? usuarioId = 7, ApiFalsa? api})
    : usuario = usuarioId,
      api = api ?? ApiFalsa() {
    var n = 0;
    cola = ColaLecturas(
      api: this.api,
      usuarioActual: () async => usuario,
      ahora: () => ahora,
      almacen: almacen,
      programar: programador.call,
    );
    servicios = ServiciosConocimiento(
      api: this.api,
      colaLecturas: cola,
      copias: CopiasMovil(
        api: this.api,
        usuarioActual: () async => usuario,
        almacen: disco,
        programar: programadorCopias.call,
      ),
      usuarioActual: () async => usuario,
      cargarMascota: (id) async => mascotasPedidas.add(id),
      recargarIdentidad: (id) async => identidadesRecargadas.add(id),
      precargarCuarto: (_, id) async =>
          cuartosPrecargados.add((id, List.of(mascotasPedidas))),
      celebrar: (codigos) async => celebrados.addAll(codigos),
      compartir: (texto) async => compartidos.add(texto),
      preguntarComoNosConociste: (_) async {
        preguntasComoNosConociste++;
        encuestaPendiente = false;
      },
      ofrecerIdentidad: (_, id) async {
        identidadesOfrecidas.add(id);
        identidadPendiente = false;
      },
      permisoAvisos: () async => permisoAvisos,
      pedirAvisos: (id) async {
        avisosPedidos.add(id);
        if (avisosConcedidos) permisoAvisos = true;
        return avisosConcedidos;
      },
      encuestaPendiente: () async => encuestaPendiente,
      identidadPendiente: (_) async => identidadPendiente,
      guardarNori: (context, {required origen}) async {
        guardarOfrecidos.add(origen);
        if (guardarReal) return guardarNoriDeLaApp(context, origen: origen);
        await esperaGuardar?.future;
        return resultadoGuardar;
      },
      bloqueadoEnAjustes: () async => ajustesBloqueados,
      abrirAjustes: () async {
        ajustesAbiertos++;
        return true;
      },
      ahora: () => ahora,
      nuevoReproductor: () {
        final r = ReproductorFalso();
        reproductores.add(r);
        return r;
      },
      nuevaClave: () => 'clave-${++n}',
      barajar: (indices) {
        final alReves = indices.reversed.toList();
        indices
          ..clear()
          ..addAll(alReves);
      },
    );
  }

  int? usuario;
  final ApiFalsa api;
  final AlmacenFalso almacen = AlmacenFalso();
  final ProgramadorFalso programador = ProgramadorFalso();

  /// Lo guardado para leer sin conexión.
  final CopiasFalsas disco = CopiasFalsas();
  final ProgramadorFalso programadorCopias = ProgramadorFalso();
  late ColaLecturas cola;
  late ServiciosConocimiento servicios;
  DateTime ahora = DateTime.utc(2026, 11, 18, 9);
  final List<ReproductorFalso> reproductores = [];
  final List<String> celebrados = [];
  final List<String> compartidos = [];
  final List<int> mascotasPedidas = [];
  final List<int> identidadesRecargadas = [];

  /// De quién se ha precargado el cuarto y qué Noris se habían leído ya.
  final List<(int, List<int>)> cuartosPrecargados = [];
  int preguntasComoNosConociste = 0;
  final List<int> identidadesOfrecidas = [];

  /// Lo que el móvil responde sobre los avisos y lo que queda por preguntar.
  bool permisoAvisos = false;
  bool avisosConcedidos = true;
  final List<int> avisosPedidos = [];
  bool encuestaPendiente = true;
  bool identidadPendiente = true;

  /// Los orígenes con que se abrió «Guarda a Nori» y lo que contesta.
  final List<String> guardarOfrecidos = [];
  ResultadoGuardaANori? resultadoGuardar = ResultadoGuardaANori.masTarde;

  /// Con una, «Guarda a Nori» no contesta hasta que se complete.
  Completer<void>? esperaGuardar;

  /// Abre la hoja de verdad en vez de contestar [resultadoGuardar].
  bool guardarReal = false;

  /// Los avisos ya solo se activan en Ajustes, y las veces que se abrieron.
  bool ajustesBloqueados = false;
  int ajustesAbiertos = 0;

  /// Los servicios por encima de un `MaterialApp` en español con las
  /// identidades, como en la app.
  Widget app(Widget hijo) => AmbitoConocimiento(
    servicios: servicios,
    child: MaterialApp(
      navigatorKey: nordayNavigatorKey,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        NordayCoreLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.deTema(temaEquipadoNotifier.value),
      home: hijo,
    ),
  );

  /// Lo que se monta dentro de una pestaña del shell.
  Widget pestana(Widget hijo) => app(Scaffold(body: hijo));
}

/// Carga Literata de verdad. En un test, las letras del `pubspec.yaml` no se
/// cargan solas y todo sale en Ahem (cada letra, un cuadrado de 1 em): sirve
/// para saber si un texto cabe. Una vez por fichero de test, en `setUpAll`.
Future<void> cargarLiterata() async {
  final cargador = FontLoader('Literata')
    ..addFont(rootBundle.load('assets/letras/Literata-Regular.ttf'))
    ..addFont(rootBundle.load('assets/letras/Literata-Italic.ttf'))
    ..addFont(rootBundle.load('assets/letras/Literata-Bold.ttf'));
  await cargador.load();
}

/// Deja pasar el tiempo sin esperar a que se calme: Nori y el fondo de la
/// identidad se animan sin fin, `pumpAndSettle` no volvería.
Future<void> asentar(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Las vibraciones que lanza la app en este test, como
/// `'HapticFeedbackType.lightImpact'`.
List<String> escucharVibracion(WidgetTester tester) {
  final vibraciones = <String>[];
  final mensajero = tester.binding.defaultBinaryMessenger;
  mensajero.setMockMethodCallHandler(SystemChannels.platform, (llamada) async {
    if (llamada.method == 'HapticFeedback.vibrate') {
      vibraciones.add('${llamada.arguments}');
    }
    return null;
  });
  addTearDown(
    () => mensajero.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return vibraciones;
}

const identidadesPrueba = [
  'TEMA_PROFUNDIDAD',
  'TEMA_NEOTOKYO_PLUS',
  'TEMA_DULCE',
];

Future<AppLocalizations> textos() =>
    AppLocalizations.delegate.load(const Locale('es'));

/// Identidad, tamaño de letra y de pantalla para este test; al acabar lo
/// deja todo como estaba.
void pantalla(
  WidgetTester tester, {
  String identidad = 'TEMA_PROFUNDIDAD',
  double letra = 1,
  Size tamano = const Size(320, 640),
}) {
  aplicarIdentidadEquipada(identidad);
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    aplicarIdentidadEquipada(null);
  });
}
