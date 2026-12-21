import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'entorno.dart';
import 'l10n/app_localizations.dart';
import 'services/api_conocimiento.dart';
import 'services/servicios_conocimiento.dart';
import 'services/usuario_actual.dart';
import 'widgets/portal_conocimiento.dart';

void main() {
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
  // Las siete familias van empaquetadas en google_fonts/. Sin esto el paquete
  // se las baja por HTTP en el primer arranque: la app se ve con la fuente por
  // defecto hasta que llegan, y sin red no llegan nunca.
  GoogleFonts.config.allowRuntimeFetching = false;
  runApp(
    ConocimientoApp(
      servicios: ServiciosConocimiento(
        api: ApiConocimientoHttp(),
        usuarioActual: usuarioIdActual,
        cargarMascota: cargarMascotaDelBackend,
        celebrar: CelebracionService.mostrar,
        compartir: (texto) async {
          await SharePlus.instance.share(ShareParams(text: texto));
        },
        preguntarComoNosConociste: ComoNosConociste.preguntarSiToca,
        flavor: appFlavor,
      ),
    ),
  );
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
          title: 'Norday Conocimiento',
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
          builder: (context, child) =>
              conCintaDeEntorno(appFlavor, child ?? const SizedBox.shrink()),
          home: home ?? const SplashScreen(),
        );
      },
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  /// El tema equipado no se puede cargar en `main()`: antes del login no hay
  /// ni usuarioId ni token. Va aquí, cuando ya hay sesión guardada.
  Future<String?> _checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return null;
    final usuarioId = prefs.getInt('usuarioId');
    if (usuarioId != null) {
      await Equipamiento.cargarDeUsuarioSiSePuede(usuarioId);
    }
    return token;
  }

  @override
  Widget build(BuildContext context) {
    // El del core: sin `rutaImagen` pinta a Nori (D-133). El icono y el
    // arranque propios de Conocimiento llegan con su arte.
    return SplashGenerico<String?>(
      colorFondo: const Color(0xFF0A1628),
      wordmark: 'Norday Conocimiento',
      tarea: _checkSession,
      onListo: (context, token) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => token != null
                ? const PortalConocimiento()
                : const LoginScreen(destinoTrasLogin: destinoTrasLogin),
          ),
        );
      },
    );
  }
}

/// Adónde va el motor cuando la sesión ya es buena. `LoginScreen` no puede
/// conocer las pantallas de esta app, así que se las enchufamos desde aquí.
///
/// `mostrarOnboarding` se ignora a propósito: significa "la cuenta se acaba de
/// crear", no "este usuario ya configuró sus categorías en esta app", y con
/// una cuenta compartida entre apps del ecosistema no son lo mismo. Quien lo
/// decide es [PortalConocimiento], preguntándoselo al backend. El parámetro
/// se queda porque la firma la exige `LoginScreen`.
Widget destinoTrasLogin(BuildContext context, bool mostrarOnboarding) =>
    const PortalConocimiento();
