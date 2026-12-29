# Estructura de la app

## Arranque y portal
`main()` fija `ApiServiceCore.appId = 'conocimiento'`, llama a
`registrarTextosConocimiento()` (`TextosApp.registrar`: **obligatorio**, si no el
core habla de hábitos a un invitado), monta `ServiciosConocimiento` bajo
`AmbitoConocimiento` y arranca con `SplashScreen`.

**Lo normal es no esperar a la red.**
`comprobarSesion` (`services/arranque.dart`) mira, en este orden: 1) si hay que
actualizar (`VersionMinimaService.hayQueActualizarAlArrancar`): con la última versión
mínima que supo el móvil, si la instalada llega, sigue y pregunta por detrás (si ha
subido, la pantalla de actualizar sale al contestar); si no llega, espera al servidor,
que es quien manda;
2) si había sesión y ya no vale (`caducada`: al login con el aviso); 3) la
sesión local con `ApiServiceCore.getUsuarioLocal()` — el token va cifrado en el
almacén seguro, así que solo lo da el core, nunca `SharedPreferences` —, y con
ella, por detrás, la identidad y las prendas guardadas
(`Equipamiento.cargarAlArrancar`), el registro del móvil para los avisos y
Crashlytics; 4) el
invitado que guarda el móvil (`ArranqueInvitado`), que entra solo. Sin nada de
eso, la bienvenida del core (Google, correo o «Empezar sin cuenta»).

Con sesión entra `PortalConocimiento`. **Quien ya entró alguna vez en ese móvil**
(`conocimiento_ha_entrado_<id>`) pasa directo a `HomeShell`, con red o sin ella, con
lo último que se supo de los retos (`conocimiento_retos_activos_<id>`), y `GET /temas`
va por detrás. **La primera vez** sí se pregunta: si `nuevo` (aún no ha guardado temas
ni ha leído nada en esta app), la entrada; si no, `HomeShell`. Lo decide el backend,
no un dato local.

**Si el servidor deja de admitir la sesión** (un 401: caducada, la contraseña cambiada
en otro móvil o la cuenta borrada desde otra app de Norday), el core la quita y llama a
`ApiServiceCore.alCaducarSesion`; aquí es `alPerderSesion` (`services/arranque.dart`): al
login con el aviso y fuera las copias del móvil (`sin-conexion.md`). Un invitado no se
entera: el core renueva su sesión solo.

## La entrada corta
Bienvenida → `EntradaScreen` (`screens/entrada_screen.dart`) → la píldora elegida →
Match. Solo la primera vez de esa cuenta; la bienvenida del core no se toca. **No se
eligen temas** (Quim, 29-dic): Nori pregunta «¿Cuál te cuento primero?» y enseña el gancho
de una píldora de cada tema, con su dibujo; se toca una, o «Elige tú, Nori», que abre una
de las que se ven. Los temas quedan todos encendidos y se cambian en «Tus temas».

- **Los ganchos los da el servidor** (`GET /match?subtemaId=`, uno por tema, a la vez, de
  un subtema suyo al azar; si de ese no hay, de otro). Cuatro sitios: con menos temas, más
  de los que hay, por turnos (`repartirGanchos`); con más, cuatro al azar en su orden. Con
  una sola, «¿Te cuento esta?», sin botón. Un gancho largo se ve entero: la tarjeta crece
  (`GanchoEntrada`).
- **Mientras llegan**, los huecos. Si uno tarda más de 4 s y ya hay otros, salen esos. Si
  falla alguno, los demás ocupan su sitio; si fallan todos, el error con «Reintentar».
- **Al elegir** (`PortalConocimiento._abrirPrimera`) se abre la píldora por su portada,
  encima, y es como un corazón de Match: queda en «Por leer» (`ponerEnCola`). El shell se
  monta debajo cuando ella ya tapa la pantalla y está apuntada en «Por leer» (4 s como
  mucho), para que no asome ni Match la repita. Si se cierra antes, se monta en ese
  momento: nunca se vuelve a la entrada.
- **No sale más**: en ese móvil, por `conocimiento_ha_entrado_<id>`, que se pone al elegir;
  en otro, porque se guardan los temas tal como están (`PUT /temas`, sin nada apagado), y
  eso es lo que dice que ya no es nuevo. Va por detrás; si falla, el servidor los da por
  encendidos igual.
- **Sin ninguna que enseñar** no hay entrada: va al shell, sin apuntar nada; saldrá cuando
  las haya.

**Qué se pide y cuándo.** Nada antes de leer. **El primer día, el aviso; desde el
segundo, la identidad y «¿Cómo nos conociste?», nunca las dos juntas.** Lo decide
`queToca(EstadoEntrada)` (`services/que_toca.dart`, función pura), por orden: si
no se ha preguntado por los avisos y el permiso no está dado, `avisos` (también el
primer día); si es el primer día, nada más; `guardar` (invitado y, o racha ≥ 7 sin
la de 7 ofrecida, o racha ≥ 3 sin la de 3 ni la de 7); `avisosOtraVez` (dijo que
no, sin permiso, racha ≥ 3, no se ha hecho ya y hoy no se ha ofrecido guardar);
`identidad` y `comoNosConociste`. Las tarjetas que vengan añaden casos ahí.

- **Lo que se guarda** (`SharedPreferences`, por usuario, en `services/entrada.dart`):
  el día local de la primera píldora completa (`conocimiento_primer_reto_<id>`: la
  clave es de cuando pedía un reto; `yyyy-MM-dd`, se pone una vez con
  `servicios.ahora()`), si ya se preguntó por los
  avisos (`conocimiento_avisos_preguntado_<id>`), las veces que se ofreció la
  identidad (`conocimiento_identidad_ofrecida_<id>`), qué se ofreció de guardar la cuenta (`conocimiento_guardar_<id>`: el
  día y `3`/`7`) y si ya se volvió a ofrecer avisar
  (`conocimiento_avisos_otra_vez_<id>`). «Primer día» es que ese día sea hoy.
- **Los avisos** van en el fin de la píldora (`la-pildora.md`, «El fin»), no al salir.
- **Al salir** (`preguntasDeEntrada`, solo con la píldora completa: leída y, si
  trae reto, contestado): una sola cosa, guardar la cuenta, los avisos otra vez, la
  identidad o la encuesta según `queToca`; el primer día, ninguna. La racha
  (`racha:`) la pasa la pantalla: viene en la respuesta de la lectura, y sin ella no
  se ofrece lo que dependa de ella. «Guarda a Nori» va por `servicios.guardarNori`
  (ver `cuenta-invitado-conocimiento.md`). Los avisos otra vez son una hoja
  (`widgets/hoja_avisos.dart`, con la `TarjetaAvisos` del fin): «Sí» pide el
  permiso o, si el sistema ya no pregunta (`bloqueadoEnAjustes`), abre los
  ajustes. Se mira sin enseñar con `ServiciosConocimiento.identidadPendiente` y
  `encuestaPendiente`. Sin red, o si algo falla, no se pregunta y se sale como
  siempre.
- La identidad se ofrece hasta tres veces por usuario y móvil, con «Ahora no»; sin
  red no se ofrece. Hasta entonces se ve la identidad de serie. Elegirla entra directo:
  su logro se da igual, sin ventana (del core). La muestra de cada identidad es Match
  en pequeño (`MuestraConocimiento`, registrada en `TextosApp.muestraIdentidad`; sin
  ella, el core enseñaría los hábitos). Excepción del
  core: con Google o correo, si no hay identidad, el core la pone antes de
  `destinoTrasLogin`; el camino corto es el del invitado.

## El shell
`lib/screens/home_shell.dart`: la barra es **Match · Biblioteca · Nori · Menú**
(`pestanasConocimiento`, con los textos de `textos_conocimiento.dart`), con el aspecto
que da el core a las tres apps (`barraNavegacionIdentidad`: la elegida, en una
pastilla). El fondo de lo que se lee es `FondoIdentidad.conTexto()`. Las tres
primeras son `PestanaConocimiento` y la app abre en Match; «Menú» es el cuarto
destino y no es una pestaña: abre el panel del core (`menu_conocimiento.dart`),
con los Ajustes (`ajustes_screen.dart`) dentro (`menu-y-aviso.md`).
Cada pestaña se monta al visitarla por primera vez y sigue viva (`IndexedStack`);
la que no se ve tiene `TickerMode` apagado.

Son **solo el cuerpo**: sin `Scaffold`, `AppBar`, `SafeArea` ni fondo (los pone
el shell). Reciben `activa` (si es la que se ve). El texto de la pestaña de Nori
es el nombre que le puso el usuario (`nombreMascotaNotifier`) o, vacío, «Nori».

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
- `avisarCambio()`: algo del usuario cambió (lectura, respuesta, guardado, por
  leer); Match, la Biblioteca y las copias del móvil lo oyen.
- `avisarTemas()`: ha cambiado «Tus temas»; Match empieza de cero.
- `verSolo(subtema)`: Match enseña solo ese; con `null`, los elegidos.
- `avisarCuentaGuardada()`: el invitado guardó su cuenta; el shell relee el
  usuario y vuelve a montar las pestañas con el id nuevo.
- `solicitarRefrescoMascota()` (del core): se ha cobrado un premio; el shell
  vuelve a leer a Nori y quien lo pinta escucha `faseMascotaNotifier`.

Al volver a la app, el shell envía la cola y vuelve a leer a Nori y lo puesto
(identidad, ropa y cuarto): pueden venir cambiados de otra app de Norday. Y al
saber el usuario baja el arte del cuarto (`precargarCuarto`), una vez.

Atrás: desde otra pestaña, a Match; en Match, dos pulsaciones en menos de 2 s.

## Lo que se mide

`AnalyticsConocimiento` (`services/`), encima de `AnalyticsCore`: solo lo que el
servidor no puede saber. Sale por Firebase, que arranca en `main()`
(`variantes-y-entornos.md`); si no ha arrancado, los eventos se pierden sin
romper nada. Ningún método lanza y se llaman con `unawaited`. Nunca lo que se
elige en «¿Tú qué crees?»: no sale del móvil. Entrar, darse de alta y «Guarda a
Nori» los mide el core.

| Evento | Cuándo | Parámetros |
|---|---|---|
| `entrada_pildora` | se elige la primera, en la entrada | `pildora`, `elige` (`usuario`, `nori`) |
| `temas_cambiados` | se guarda «Tus temas» con algo cambiado | `encendidos` |
| `pildora_empezada` | se pasa de la portada | `pildora` |
| `pildora_abandonada` | se cierra a medio leer (no al releer) | `pildora`, `pagina`, `total` |
| `pregunta_previa` | al terminar una con pregunta | `pildora`, `contestada` |
| `reto_dejado` | «Dejarlo para luego» | `pildora` |
| `freno_visto`, `freno_decision` | sale el freno; qué se hace | `faltan`; `decision` |
| `avisos_pregunta` | se contesta a la tarjeta de los avisos o a su segunda vez | `respuesta`: `si`, `denegado`, `no`, `si_2`, `denegado_2`, `no_2` |
| `match_decision` | se decide en Match | `decision`: `si`, `no`, `deshacer` |
| `recuerdo_idea` | se contesta a «¿Te acuerdas de esta idea?» | `respuesta`: `si`, `releer`, `ahora_no` |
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
