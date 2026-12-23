import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show SystemChrome, SystemUiMode, appFlavor, rootBundle;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:share_plus/share_plus.dart';
import 'entorno.dart';
import 'l10n/app_localizations.dart';
import 'l10n/logros_conocimiento.dart';
import 'l10n/textos_conocimiento.dart';
import 'services/api_conocimiento.dart';
import 'services/arranque.dart';
import 'services/cola_lecturas.dart';
import 'services/copias_movil.dart';
import 'services/crashlytics_service.dart';
import 'services/entrada.dart';
import 'services/guardar_nori.dart';
import 'services/identidad_al_volver.dart';
import 'services/servicios_conocimiento.dart';
import 'services/usuario_actual.dart';
import 'theme/barras_sistema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await fijarOrientacionVertical();
  // De borde a borde también antes de Android 15, donde no viene de serie.
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  // Antes que nada: si el flavor y la URL del backend no van juntos, no se
  // arranca. Así la app de prueba no escribe en producción ni un AAB de Play
  // sale apuntando a staging (lib/entorno.dart, copiado de Focus).
  final motivoEntorno = errorDeEntorno(
    flavor: appFlavor,
    url: ApiServiceCore.baseUrl,
  );
  if (motivoEntorno != null) {
    runApp(PantallaEntornoIncorrecto(motivo: motivoEntorno));
    return;
  }
  // El motor manda esto en la cabecera X-Norday-App: es lo que le dice al
  // backend de qué app son los catálogos que pide.
  ApiServiceCore.appId = 'conocimiento';
  registrarTextosConocimiento();
  registrarLogrosConocimiento();
  VersionMinimaService.vigilarAlVolver();
  // Las siete familias van empaquetadas en google_fonts/. Sin esto el paquete
  // se las baja por HTTP en el primer arranque: la app se ve con la fuente por
  // defecto hasta que llegan, y sin red no llegan nunca.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(licenciasDeFuentes);
  await arrancarFirebase();
  await SonidoService.cargarPreferencia();
  // La sesión caduca con la app abierta: el core ya la ha borrado; aquí solo se
  // lleva al login con el aviso.
  ApiServiceCore.alCaducarSesion = () {
    nordayNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(
          destinoTrasLogin: destinoTrasLogin,
          sesionCaducada: true,
        ),
      ),
      (_) => false,
    );
  };
  final api = ApiConocimientoHttp();
  final servicios = ServiciosConocimiento(
    api: api,
    colaLecturas: ColaLecturas(api: api, usuarioActual: usuarioIdActual),
    copias: CopiasMovil(api: api, usuarioActual: usuarioIdActual),
    usuarioActual: usuarioIdActual,
    cargarMascota: cargarMascotaDelBackend,
    recargarIdentidad: recargarIdentidadAlVolver,
    precargarCuarto: (context, usuarioId) =>
        precargarCuarto(context, usuarioId: usuarioId),
    celebrar: CelebracionService.mostrar,
    compartir: (texto) async {
      await SharePlus.instance.share(ShareParams(text: texto));
    },
    preguntarComoNosConociste: ComoNosConociste.preguntarSiToca,
    ofrecerIdentidad: ofrecerIdentidadSiFalta,
    permisoAvisos: NotificacionesService.concedido,
    pedirAvisos: NotificacionesService.pedirYRegistrar,
    encuestaPendiente: () async => !await ComoNosConociste.yaPreguntado(),
    identidadPendiente: identidadPendiente,
    guardarNori: guardarNoriDeLaApp,
    flavor: appFlavor,
  );
  // Cómo se lee en este móvil: sin esperar, que no retrase el arranque.
  unawaited(servicios.cargarLectura());
  runApp(ConocimientoApp(servicios: servicios));
}

/// Avisos, medición y errores. Va después de comprobar el entorno y antes de lo
/// demás, para que un fallo de lo de abajo ya llegue a Crashlytics. Si Firebase
/// no arranca, la app sigue: solo se queda sin avisos ni medición.
Future<void> arrancarFirebase() async {
  try {
    await Firebase.initializeApp();
    await CrashlyticsService.inicializar();
  } catch (e) {
    debugPrint('Firebase no ha arrancado: $e');
  }
}

/// La OFL obliga a distribuir la licencia con la fuente: una por familia.
Stream<LicenseEntry> licenciasDeFuentes() async* {
  for (final familia in const [
    'Caveat',
    'Chakra_Petch',
    'IBM_Plex_Sans',
    'Manrope',
    'Nunito',
    'Quicksand',
    'Space_Grotesk',
  ]) {
    yield LicenseEntryWithLineBreaks([
      'google_fonts',
    ], await rootBundle.loadString('google_fonts/OFL-$familia.txt'));
  }
  yield LicenseEntryWithLineBreaks([
    'Literata',
  ], await rootBundle.loadString('assets/letras/OFL-Literata.txt'));
}

class ConocimientoApp extends StatelessWidget {
  const ConocimientoApp({super.key, required this.servicios, this.home});

  final ServiciosConocimiento servicios;

  /// Para los tests; si es `null`, el [SplashScreen].
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return AmbitoConocimiento(servicios: servicios, child: _app());
  }

  Widget _app() {
    return ValueListenableBuilder<TokensContextuales>(
      valueListenable: temaEquipadoNotifier,
      builder: (context, tema, _) {
        final barras = estiloBarras(arriba: tema.bg, abajo: tema.bg);
        final aspecto = AppTheme.deTema(tema);
        return MaterialApp(
          // El del paquete, no uno propio: CelebracionService lo necesita.
          navigatorKey: nordayNavigatorKey,
          onGenerateTitle: (context) => AppLocalizations.of(context)!.appNombre,
          debugShowCheckedModeBanner: false,
          // Las identidades del ecosistema, como Habits y Focus (decisión 10
          // de la especificación): fuera el tema propio de papel y Fraunces.
          // La hora y la batería, legibles sobre el fondo de la identidad: el
          // `AppBar` transparente del core las pondría siempre blancas.
          theme: aspecto.copyWith(
            appBarTheme: aspecto.appBarTheme.copyWith(
              systemOverlayStyle: barras,
            ),
          ),
          // Español fijo: esta app no tiene selector de idioma. El delegate del
          // motor sigue haciendo falta porque sus pantallas compartidas
          // (LoginScreen y compañía) sacan de ahí sus textos.
          locale: const Locale('es'),
          supportedLocales: const [Locale('es')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            NordayCoreLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // Debajo, para las pantallas sin `AppBar`: sin esto se quedaría lo
          // que puso la última (el cuarto de Nori). La cinta «PRUEBA», encima.
          builder: (context, child) => BarrasSistema(
            arriba: tema.bg,
            abajo: tema.bg,
            child: conCintaDeEntorno(
              appFlavor,
              child ?? const SizedBox.shrink(),
            ),
          ),
          home: home ?? const SplashScreen(),
        );
      },
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // La entrada de Norday Habits y Norday Focus con el Nori de esta app.
    // Igual que la pantalla del sistema (`flutter_native_splash` en el
    // pubspec): Nori con el libro a 288 dp y la marca abajo, a 60 dp del
    // borde. Sin wordmark: el «Norday» ya va en la marca.
    return SplashGenerico<Sesion>(
      rutaImagen: 'assets/branding/arranque_centro.png',
      colorFondo: const Color(0xFF0A1628),
      anchoImagen: 288,
      rutaMarca: 'assets/branding/arranque_marca.png',
      anchoMarca: 200,
      altoMarca: 80,
      margenInferiorMarca: 60,
      tarea: comprobarSesion,
      onListo: (context, sesion) {
        if (sesion.actualizar) {
          VersionMinimaService.bloquear();
          return;
        }
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => destinoDe(context, sesion)),
        );
      },
    );
  }
}
