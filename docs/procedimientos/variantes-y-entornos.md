# Variantes: produccion y prueba

Las reglas están en el `CLAUDE.md`; los comandos, en el `README.md`. Aquí, el
detalle.

| Flavor | Paquete | Nombre | Backend |
|---|---|---|---|
| `produccion` | `com.norday.conocimiento` | Norday Conocimiento | Producción (por defecto) |
| `prueba` | `com.norday.conocimiento.prueba` | Conocimiento PRUEBA | Staging, con `--dart-define=NORDAY_API_URL=https://staging-api.norday.app/api` |

- **`lib/entorno.dart`** para la app en «Entorno incorrecto», sin hacer ninguna
  petición, si el flavor y la URL no cuadran.
- **Cinta «PRUEBA»** arriba a la derecha en todas las pantallas de la de prueba
  (`conCintaDeEntorno`, en el `builder` del `MaterialApp`). Sin cinta, es
  producción.
- **El nombre visible** sale de `manifestPlaceholders["appLabel"]` en
  `android/app/build.gradle.kts`.
- **El `applicationId` se puede cambiar hasta la primera subida a Play**; desde
  entonces, nunca.

## El icono

Nori con un libro sobre terracota (marketing, 8-dic-2026), igual en las dos
variantes: las distinguen el nombre y la cinta. Las cuatro capas de `store/` van
tal cual, sin márgenes añadidos. Los ficheros de `android/` se generaron con
`flutter_launcher_icons` y la configuración de Focus (inset 0); el redondo de
Android 7, recortando en círculo la capa `legado_512`. Si cambia el arte, se
rehacen los dos.

## Con qué se firma

| Build | Firma | R8 |
|---|---|---|
| `flutter run`, `--profile` | la de depuración del PC | no |
| `--release` | la clave de subida (`android/key.properties`); sin ese fichero, falla | sí |

Una APK no sustituye a otra con distinta firma: al pasar de `--profile` a
`--release` hay que desinstalar antes «Conocimiento PRUEBA» del móvil. Un
invitado pierde entonces sus datos de prueba.

## Firebase y Google

- **Las dos apps** (`com.norday.conocimiento` y `….prueba`) están en el **mismo
  proyecto de Firebase** que Habits y Focus (`habitos-app-5a054`): el login con
  Google del core usa su cliente web y los avisos los manda ese backend.
- **`android/app/google-services.json`**, con las dos. No se versiona. **Sin él,
  Gradle no compila** (plugin de Google Services): se baja de Firebase,
  Configuración del proyecto.
- `arrancarFirebase()` (`main.dart`) va después de comprobar el entorno. Si
  Firebase no arranca, la app sigue, sin avisos, medición ni errores.
- **Crashlytics** (`services/crashlytics_service.dart`) solo recoge en release.
- **El móvil se registra para los avisos** al entrar (el core) y al abrir la app
  con la sesión guardada (`registrarMovil`), solo si el permiso ya está dado.
  **El permiso se pide tras el primer reto contestado** (tarjeta del fin,
  `ServiciosConocimiento.pedirAvisos` = `NotificacionesService.pedirYRegistrar`).
  Falta verlo en el móvil: el diálogo de Android 13+ y que el aviso llega.
- **Google** necesita un **cliente OAuth de Android por paquete y huella** en
  Google Cloud (depuración, subida y, ya en Play, las de firma de Play): Firebase
  no los crea al añadir huellas. Hoy está el de la de prueba con la clave de
  depuración del PC.
