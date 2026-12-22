# Estructura de la app

## Arranque y portal
`main()` fija `ApiServiceCore.appId = 'conocimiento'`, llama a
`registrarTextosConocimiento()` (`TextosApp.registrar`: **obligatorio**, si no el
core habla de hábitos a un invitado), monta `ServiciosConocimiento` bajo
`AmbitoConocimiento` y arranca con `SplashScreen`.

`comprobarSesion` (`services/arranque.dart`) mira, en este orden: 1) si la
versión instalada está por debajo de la mínima (`actualizar`: se bloquea);
2) si había sesión y ya no vale (`caducada`: al login con el aviso); 3) la
sesión local con `ApiServiceCore.getUsuarioLocal()` — el token va cifrado en el
almacén seguro, así que solo lo da el core, nunca `SharedPreferences`; 4) el
invitado que guarda el móvil (`ArranqueInvitado`), que entra solo. Sin nada de
eso, la bienvenida del core (Google, correo o «Empezar sin cuenta»).

Con sesión entra `PortalConocimiento`: pide `api.preferencias()` una sola vez
(otra en «Reintentar»). Con una rama en `QUIERE` va a `HomeShell`. Sin ninguna es
la primera vez de esa cuenta en esta app: **activa todas las ramas sin
preguntar** (22-dic-2026: con tres no hay nada que elegir; se volverá a preguntar
cuando haya cinco) y abre la entrada (`HomeShell(abrirPrimera: true)` →
`abrirEntrada`). Lo decide el backend, no un dato local. Se cambian en «Tus
ramas» (Menú), con un interruptor por rama.

## La entrada corta
Bienvenida → `EntradaScreen` (`screens/entrada_screen.dart`) → la píldora. Solo
la primera vez de esa cuenta; la bienvenida del core no se toca. Son dos
pantallas sobre `FondoIdentidad`, sin `AppBar`:

1. **Nori** se presenta (`MascotaAnimadaViva` a 220, «Hola, soy Nori» o su
   nombre; el aviso del huevo, solo con la fase `HUEVO`) y «Vamos». `primeras()`
   (`GET pildoras/primeras`) se pide ya al montarla.
2. **Tres portadas**, una por rama, en el color de su rama (a lo ancho, con
   `DibujoPortada` a 104; con letra > 1,5 o a menos de 260 de ancho, sin dibujo).
   Al tocar una: las otras (`ponerEnCola`, en orden, sin esperar y sin que un
   fallo se vea), luego `avisarCambio()`, y la entrada se **sustituye** por la
   píldora (al cerrarla se vuelve a Hoy). Se mide `entrada_elegida` (`pildora`,
   `posicion` desde 1). Entran con un fundido (`AppMovimiento.corto`), ninguno con
   «reducir movimiento». Se enseñan tres como mucho.

«Vamos» espera a `primeras()` tres segundos como mucho. Con menos de dos
portadas, con 400/404 (servidor sin actualizar), sin red o si tarda, no se
muestra nada: se abre la primera píldora de `hoy()` como antes, y sin ella se
cierra la entrada y queda Hoy. Atrás en Nori lleva a Hoy; en las portadas, a Nori.

**Qué se pide y cuándo.** Nada antes de leer. **El primer día, el aviso; desde el
segundo, la identidad y «¿Cómo nos conociste?», nunca las dos juntas.** Lo decide
`queToca(EstadoEntrada)` (`services/que_toca.dart`, función pura), por orden: si
no se ha preguntado por los avisos y el permiso no está dado, `avisos` (también el
primer día); si es el primer día, nada más; `guardar` (invitado y, o racha ≥ 7 sin
la de 7 ofrecida, o racha ≥ 3 sin la de 3 ni la de 7); `avisosOtraVez` (dijo que
no, sin permiso, racha ≥ 3, no se ha hecho ya y hoy no se ha ofrecido guardar);
`identidad` y `comoNosConociste`. Las tarjetas que vengan añaden casos ahí.

- **Lo que se guarda** (`SharedPreferences`, por usuario, en `services/entrada.dart`):
  el día local del primer reto contestado (`conocimiento_primer_reto_<id>`,
  `yyyy-MM-dd`, se pone una vez con `servicios.ahora()`), si ya se preguntó por los
  avisos (`conocimiento_avisos_preguntado_<id>`), las veces que se ofreció la
  identidad, qué se ofreció de guardar la cuenta (`conocimiento_guardar_<id>`: el
  día y `3`/`7`) y si ya se volvió a ofrecer avisar
  (`conocimiento_avisos_otra_vez_<id>`). «Primer día» es que ese día sea hoy.
- **Los avisos** van en el fin de la píldora (`la-pildora.md`, «El fin»), no al salir.
- **Al salir** (`preguntasDeEntrada`, solo con el reto contestado): una sola cosa,
  guardar la cuenta, los avisos otra vez, la identidad o la encuesta según
  `queToca`; el primer día, ninguna. La racha (`racha:`) la pasa la pantalla: sale
  de la llamada a `hoy()` del fin, y sin ella (un segundo de espera) no se ofrece
  lo que dependa de ella. «Guarda a Nori» va por `servicios.guardarNori` (ver
  `cuenta-invitado-conocimiento.md`). Los avisos otra vez son una hoja
  (`widgets/hoja_avisos.dart`, con la `TarjetaAvisos` del fin): «Sí» pide el
  permiso o, si el sistema ya no pregunta (`bloqueadoEnAjustes`), abre los
  ajustes; mide `avisos_pregunta` con `si_2`, `denegado_2` o `no_2`. Se mira sin
  enseñar con `ServiciosConocimiento.identidadPendiente` y `encuestaPendiente`. Sin
  red, o si algo falla, no se pregunta y se sale como siempre.
- La identidad se ofrece hasta tres veces por usuario y móvil, con «Ahora no»; sin
  red no se ofrece. Hasta entonces se ve la identidad de serie. Excepción del
  core: con Google o correo, si no hay identidad, el core la pone antes de
  `destinoTrasLogin`; el camino corto es el del invitado.
- Quien ya tenía la app antes de esto: su primer reto fue otro día, y se le ofrece
  el aviso una vez, en el próximo fin.

## El shell
`lib/screens/home_shell.dart`: la barra es **Hoy · Nori · Explorar · Biblioteca ·
Menú** (`pestanasConocimiento`, con los textos de `textos_conocimiento.dart`).
Las cuatro primeras son `PestanaConocimiento`; «Menú» es el quinto destino y no
es una pestaña: abre el panel del core (`menu_conocimiento.dart`). Cada pestaña
se monta al visitarla por primera vez y sigue viva (`IndexedStack`); la que no
se ve tiene `TickerMode` apagado.

| Pestaña | Fichero |
|---|---|
| Hoy | `hoy_screen.dart` |
| Nori | `MascotaScreen` del core, embebida |
| Explorar | `explorar_screen.dart` |
| Biblioteca | `biblioteca_screen.dart` |

Son **solo el cuerpo**: sin `Scaffold`, `AppBar`, `SafeArea` ni fondo (los pone
el shell). Reciben `activa` (si es la que se ve). El texto de la pestaña de Nori
es el nombre que le puso el usuario (`nombreMascotaNotifier`) o, vacío, «Nori».

Match ya no es pestaña: es una pantalla propia (`abrirMatch`) que se abre con un
botón en Explorar.

## Las barras de Android
`BarrasSistema` (`theme/barras_sistema.dart`) las deja sin fondo, en el `builder`
del `MaterialApp`; la píldora la usa otra vez porque su portada cambia el color de
arriba, y en una tarjeta sigue al papel (`la-pildora.md`). **`systemNavigationBarContrastEnforced: false`**: sin eso, Android pone un
velo casi negro detrás de los tres botones y la barra de la app se ve cortada. Un
`AnnotatedRegion<SystemUiOverlayStyle>` nuevo sale siempre de `estiloBarras`. La
hora y la batería van claras u oscuras según el fondo; una pantalla con otro
fondo arriba (el cuarto, con su techo crema) lleva `FranjaBarraEstado`.

## Avisos entre pantallas (`ServiciosConocimiento`)
- `pedirPestana(p)`: desde cualquier pantalla de encima; el shell cierra lo que
  haya y va a `p`.
- `avisarCambio()`: algo del usuario cambió (lectura, respuesta, guardado, cola);
  Hoy y las listas recargan.
- `avisarCuentaGuardada()`: el invitado guardó su cuenta; el shell relee el
  usuario y vuelve a montar las pestañas con el id nuevo.
- `solicitarRefrescoMascota()` (del core): se ha cobrado un premio; el shell
  vuelve a leer a Nori y quien lo pinta escucha `faseMascotaNotifier`.

Al volver a la app, el shell envía la cola y vuelve a leer a Nori y lo puesto
(identidad, ropa y cuarto): pueden venir cambiados de otra app de Norday. Y al
saber el usuario baja el arte del cuarto (`precargarCuarto`), una vez.

Atrás: desde otra pestaña, a Hoy; en Hoy, dos pulsaciones en menos de 2 s.

## Lo que se mide

`AnalyticsConocimiento` (`services/`), encima de `AnalyticsCore`: solo lo que el
servidor no puede saber. **Hasta que la app lleve Firebase
(`google-services.json`, `Firebase.initializeApp()`), los eventos se pierden sin
romper nada.** Ningún método lanza y se llaman con `unawaited`. Nunca lo que se
elige en «¿Tú qué crees?»: no sale del móvil.

| Evento | Cuándo | Parámetros |
|---|---|---|
| `ramas_cambiadas` | se enciende o se apaga una | `activas` |
| `pildora_empezada` | se pasa de la portada | `pildora` |
| `pildora_abandonada` | se cierra a medio leer (no al releer) | `pildora`, `pagina`, `total` |
| `pregunta_previa` | al terminar una con pregunta | `pildora`, `contestada` |
| `reto_dejado` | «Dejarlo para luego» | `pildora` |
| `freno_visto`, `freno_decision` | sale el freno; qué se hace | `faltan`; `decision` |
| `match_decision` | se decide en Match | `decision` |
| `pildora_compartida`, `pildora_escuchada` | sus botones | `pildora` |
| `lectura_ajuste` | se cierra la hoja «Aa» **con algo cambiado** (una vez; si no cambia, nada) | `paso` (0 a 4), `papel` (`aJuego`, `claro`, `sepia`, `oscuro`) |

### Cómo se lee en este móvil (`services/ajustes_lectura.dart`)

`AjustesLectura` (inmutable: `paso` 0 a 4, de serie 1; `papel`, de serie
`aJuego`) vive en un `ValueNotifier` de `ServiciosConocimiento` (`lectura`). Se
carga en `main()` sin esperar (`cargarLectura`) y se cambia con `ajustarLectura`,
que aplica al momento y guarda sin esperar. Va en `SharedPreferences`
(`conocimiento_lectura_paso`, `conocimiento_lectura_papel` con el nombre del
enum), **sin id de usuario**: es del móvil, no de la cuenta, y cerrar sesión no
lo borra (el core solo quita sus cinco claves de sesión). Un valor que no se
entiende, o un fallo al leer o al guardar, es lo de serie, sin error a la vista.
