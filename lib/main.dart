import 'dart:async';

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
import 'services/entrada.dart';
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
  runApp(
    ConocimientoApp(
      servicios: ServiciosConocimiento(
        api: api,
        colaLecturas: ColaLecturas(api: api, usuarioActual: usuarioIdActual),
        usuarioActual: usuarioIdActual,
        cargarMascota: cargarMascotaDelBackend,
        celebrar: CelebracionService.mostrar,
        compartir: (texto) async {
          await SharePlus.instance.share(ShareParams(text: texto));
        },
        preguntarComoNosConociste: ComoNosConociste.preguntarSiToca,
        ofrecerIdentidad: ofrecerIdentidadSiFalta,
        flavor: appFlavor,
      ),
    ),
  );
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
        return MaterialApp(
          // El del paquete, no uno propio: CelebracionService lo necesita.
          navigatorKey: nordayNavigatorKey,
          onGenerateTitle: (context) => AppLocalizations.of(context)!.appNombre,
          debugShowCheckedModeBanner: false,
          // Las identidades del ecosistema, como Habits y Focus (decisión 10
          // de la especificación): fuera el tema propio de papel y Fraunces.
          theme: AppTheme.deTema(tema),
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
          // La cinta «PRUEBA» en la de staging, encima de todo.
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
    // El del core: sin `rutaImagen` pinta a Nori (D-133). El icono y el
    // arranque propios de Conocimiento llegan con su arte.
    return SplashGenerico<Sesion>(
      colorFondo: const Color(0xFF0A1628),
      wordmark: 'Norday Conocimiento',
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
