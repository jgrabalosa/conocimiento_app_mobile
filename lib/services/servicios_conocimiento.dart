import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart'
    show NotificacionesService, ResultadoGuardaANori, generarClave;

import '../models/pestana.dart';
import '../models/temas.dart';
import 'ajustes_lectura.dart';
import 'api_conocimiento.dart';
import 'cola_lecturas.dart';
import 'copias_movil.dart';
import 'reproductor_audio.dart';

/// Todo lo que las pantallas necesitan de fuera. En la app se monta en
/// `main()`; en los tests, con falsos.
class ServiciosConocimiento {
  ServiciosConocimiento({
    required this.api,
    required this.colaLecturas,
    required this.copias,
    required this.usuarioActual,
    required this.cargarMascota,
    required this.recargarIdentidad,
    required this.precargarCuarto,
    required this.celebrar,
    required this.compartir,
    required this.preguntarComoNosConociste,
    required this.ofrecerIdentidad,
    required this.permisoAvisos,
    required this.pedirAvisos,
    required this.encuestaPendiente,
    required this.identidadPendiente,
    required this.guardarNori,
    this.flavor,
    DateTime Function()? ahora,
    String Function()? nuevaClave,
    void Function(List<int> indices)? barajar,
    ReproductorAudio Function()? nuevoReproductor,
    Future<bool> Function()? bloqueadoEnAjustes,
    Future<bool> Function()? abrirAjustes,
  }) : ahora = ahora ?? DateTime.now,
       bloqueadoEnAjustes =
           bloqueadoEnAjustes ?? NotificacionesService.bloqueadoEnAjustes,
       abrirAjustes = abrirAjustes ?? NotificacionesService.abrirAjustes,
       nuevoReproductor = nuevoReproductor ?? ReproductorAudioplayers.new,
       nuevaClave = nuevaClave ?? generarClave,
       barajar = barajar ?? ((indices) => indices.shuffle());

  final ApiConocimiento api;

  /// Las lecturas terminadas que aún no han llegado al servidor.
  final ColaLecturas colaLecturas;

  /// Por aquí se piden la Biblioteca y las píldoras: guarda copias para leer sin
  /// conexión.
  final CopiasMovil copias;

  /// El usuario con la sesión abierta, o `null`.
  final Future<int?> Function() usuarioActual;

  /// Lee a Nori del backend para que las pantallas la pinten con su fase.
  final Future<void> Function(int usuarioId) cargarMascota;

  /// Vuelve a leer lo puesto (identidad, ropa y cuarto) al volver a la app.
  final Future<void> Function(int usuarioId) recargarIdentidad;

  /// Baja el arte del cuarto de Nori mientras se está en otra pantalla, para
  /// que al abrirlo ya esté.
  final Future<void> Function(BuildContext context, int usuarioId)
  precargarCuarto;

  /// Celebra logros (en la app, `CelebracionService.mostrar`).
  final Future<void> Function(List<String> codigos) celebrar;

  /// Abre el diálogo de compartir del sistema.
  final Future<void> Function(String texto) compartir;

  /// «¿Cómo nos conociste?» del core, una vez por móvil.
  final Future<void> Function(BuildContext context) preguntarComoNosConociste;

  /// Ofrece elegir identidad si el usuario no tiene ninguna (hasta tres veces).
  final Future<void> Function(BuildContext context, int usuarioId)
  ofrecerIdentidad;

  /// Si el sistema ya deja avisar (en Android 12 o menos, siempre).
  final Future<bool> Function() permisoAvisos;

  /// Pide el permiso de avisos y registra el aviso. Devuelve si quedó dado.
  final Future<bool> Function(int usuarioId) pedirAvisos;

  /// «¿Cómo nos conociste?» está sin hacer en este móvil.
  final Future<bool> Function() encuestaPendiente;

  /// El usuario no tiene identidad y aún se le puede ofrecer elegirla. Si no
  /// se sabe (sin red), `false`.
  final Future<bool> Function(int usuarioId) identidadPendiente;

  /// La hoja «Guarda a Nori» del core, con el texto de [origen]. `null`: no es
  /// invitado y no se abrió. Avisa de la cuenta guardada.
  final Future<ResultadoGuardaANori?> Function(
    BuildContext context, {
    required String origen,
  })
  guardarNori;

  /// El sistema ya no enseña su diálogo de avisos: solo queda Ajustes.
  final Future<bool> Function() bloqueadoEnAjustes;

  /// Abre los ajustes de la app en el sistema.
  final Future<bool> Function() abrirAjustes;

  final String? flavor;
  final DateTime Function() ahora;

  /// Un UUID nuevo: la clave de una lectura o de una respuesta.
  final String Function() nuevaClave;

  /// Desordena los índices de las opciones de un reto.
  final void Function(List<int> indices) barajar;

  /// Un reproductor de audio nuevo, para la barra de «Escuchar».
  final ReproductorAudio Function() nuevoReproductor;

  /// Cómo se lee en este móvil. De serie hasta que se leen las preferencias.
  final ValueNotifier<AjustesLectura> lectura = ValueNotifier(
    const AjustesLectura(),
  );
  bool _lecturaTocada = false;

  /// Carga lo guardado, sin retrasar el arranque. Si mientras tanto se ha
  /// elegido algo, manda lo elegido.
  Future<void> cargarLectura() async {
    final guardado = await leerAjustesLectura();
    if (!_lecturaTocada) lectura.value = guardado;
  }

  /// Aplica al momento y recuerda.
  void ajustarLectura(AjustesLectura nuevo) {
    _lecturaTocada = true;
    lectura.value = nuevo;
    unawaited(guardarAjustesLectura(nuevo));
  }

  /// Si la app enseña lo de los retos. Lo dice el servidor al entrar
  /// (`TemasUsuario.retosActivos`); hasta entonces, no.
  bool retosActivos = false;

  final ValueNotifier<int> _cambios = ValueNotifier(0);

  /// Sube cuando cambia algo del usuario (una lectura, una respuesta, guardar,
  /// la cola): Match, la Biblioteca y las copias del móvil lo oyen.
  ValueListenable<int> get cambios => _cambios;
  void avisarCambio() => _cambios.value++;

  final ValueNotifier<int> _temasCambiados = ValueNotifier(0);

  /// Sube al guardar «Tus temas»: lo que Match tenía preparado ya no vale.
  ValueListenable<int> get temasCambiados => _temasCambiados;
  void avisarTemas() {
    _temasCambiados.value++;
    avisarCambio();
  }

  final ValueNotifier<CuentaSubtema?> _soloSubtema = ValueNotifier(null);

  /// El único subtema que enseña Match, o `null` para todos los elegidos. No
  /// cambia «Tus temas».
  ValueListenable<CuentaSubtema?> get soloSubtema => _soloSubtema;
  void verSolo(CuentaSubtema? subtema) => _soloSubtema.value = subtema;

  final ValueNotifier<PestanaConocimiento?> _pestanaPedida = ValueNotifier(
    null,
  );

  /// La pestaña que alguien pide desde cualquier sitio. El shell cierra lo que
  /// haya encima, va a ella y la suelta.
  ValueListenable<PestanaConocimiento?> get pestanaPedida => _pestanaPedida;
  void pedirPestana(PestanaConocimiento p) => _pestanaPedida.value = p;
  void soltarPestanaPedida() => _pestanaPedida.value = null;

  final ValueNotifier<int> _cuentaGuardada = ValueNotifier(0);

  /// Sube cuando el invitado guarda su cuenta: el shell relee el usuario.
  ValueListenable<int> get cuentaGuardada => _cuentaGuardada;
  void avisarCuentaGuardada() => _cuentaGuardada.value++;
}

/// Pone [ServiciosConocimiento] al alcance de toda la app. Va por encima del
/// `MaterialApp`, así que lo ven también las rutas que empuja el core.
class AmbitoConocimiento extends InheritedWidget {
  const AmbitoConocimiento({
    super.key,
    required this.servicios,
    required super.child,
  });

  final ServiciosConocimiento servicios;

  static ServiciosConocimiento de(BuildContext context) {
    final ambito = context
        .dependOnInheritedWidgetOfExactType<AmbitoConocimiento>();
    assert(ambito != null, 'Falta AmbitoConocimiento por encima');
    return ambito!.servicios;
  }

  @override
  bool updateShouldNotify(AmbitoConocimiento oldWidget) =>
      oldWidget.servicios != servicios;
}
