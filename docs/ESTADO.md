# Norday Conocimiento — estado (31-dic-2026)

Aquí: en qué estado está, qué decisiones hay que respetar, qué falta y con qué
condición. Cuando la app quede en pausa, este fichero pasa a ser su
`CIERRE.md`, como en Norday Habits y Norday Focus.

## Hecho

- **La app, programada entera** (1.0.0+1), en ramas: qué hace, en el `README.md`; qué
  lleva cada rama, abajo. `main` tiene la de antes, sin nada de esto. Nunca publicada.
- **Rediseñada del 22 al 23-dic-2026**: Match, Biblioteca, Nori y Menú; las medallas
  son logros; se lee sin conexión, y los retos, apagados.
- **Su backend**, en `main` de `habitos-app` y en producción y staging desde el 30-dic, en
  la V55 (la V54 es lo suyo; la V55, la seguridad de la cuenta).
- **Instalada el 30-dic-2026** en el móvil de Quim: «Conocimiento PRUEBA»,
  `wip-prueba-toque` `3c185c0`, contra staging, con las 57 píldoras de la primera versión y
  sus dibujos. Sustituye a la del 28-dic (`7e32bb5`), la primera con el rediseño.
- **Abrir sin esperar a la red y otras mejoras (25 y 26-dic)**, en
  `wip-conocimiento-mejoras`: la Biblioteca y las píldoras guardadas salen del móvil si
  el servidor tarda (`sin-conexion.md`); lo empezado, primero, y una sola fila de
  filtros; de Match se entraba directo a la primera tarjeta (desde el 28-dic, por la
  portada), y «Luego» se deshacía
  (`las-pestanas.md`); «¿Te acuerdas de esta idea?»; la muestra de cada identidad enseña
  esta app; y lo común del core: la barra, el fondo donde se lee, la letra de Dulce y
  las contraseñas nuevas de 8.
- **Dos arreglos de la auditoría (25-dic)**: sin red, el segundo día se puede entrar
  (`sin-conexion.md`), y las preferencias quedan fuera de la copia de Android
  (`cuenta-invitado-conocimiento.md`).
- **Las píldoras, toque a toque (28-dic)**, en `wip-toque-a-toque`: la tarjeta avanza con
  el dedo, con sus juegos y el dibujo a todo el ancho (`la-pildora.md`, «Toque a toque»).
  También las que llevan el dibujo hecho con código, que va en un repositorio privado y aquí
  es un hueco (`los-dibujos-propios.md`). Probada en tests con las 57 píldoras de la primera
  versión (25 en Lottie y 32 con código).
- **Lo que vio Quim al probarla (28 y 29-dic)**, en `wip-toque-a-toque`: Match como Tinder,
  con corazón y ✕, y la píldora por su portada (`las-pestanas.md`); el dibujo, al ritmo de su
  frase y pegado a ella (`la-pildora.md`, «Toque a toque»). Una APK anterior al 30-dic no
  enseña los dibujos hechos con código: deja un hueco.
- **Repaso a fondo (29-dic)**, en la misma rama: las 57 píldoras redibujadas en sus
  repositorios privados, la escena en su marco, portadas sobre disco claro, y arreglado lo que
  salió al usarla con prisa, sin red y con TalkBack (`test/uso_*_test.dart`).
- **La entrada nueva (29-dic)**, en la misma rama: «¿Cuál te cuento primero?», un gancho de
  cada tema, y se abre la que se elija (`estructura-de-la-app.md`). Sustituye a elegir
  temas con casillas, que se quedan en «Tus temas». Y la pregunta del principio, con un
  solo botón; el core, al día; y con la cuenta borrada, nada suyo en el móvil.
- **Firebase** (avisos, medición y errores) y el arranque propio: el código, puesto.
- **Tests**: 51 ficheros `_test.dart`; 740 tests y `flutter analyze`, en verde el
  28-dic-2026 en un clon limpio de `wip-prueba-comun` `7e32bb5`. En `wip-toque-a-toque`,
  68 ficheros y 854 tests (30-dic, en un clon limpio, con el core `v0.78.0`).

**Lo que aún no se ha visto:** está instalada, y Quim la está probando a fondo desde el
30-dic. En staging están las 57 al día. En producción, ninguna.

## Las ramas

| Rama | Qué lleva | ¿Compila sola? |
|---|---|---|
| `wip-conocimiento` | la app con el rediseño, hasta el 25-dic | sí, con el core `v0.75.0` |
| `wip-conocimiento-mejoras` | lo anterior y las mejoras. Parada: lo nuevo va en la siguiente | no: pide el core `v0.75.0` y usa piezas de la `v0.77.0` |
| `wip-toque-a-toque` | la de mejoras y las píldoras toque a toque. **Aquí se trabaja**, y aquí está la documentación al día. Espera a que Quim las vea en su móvil para entrar en ella | sí, con el core `v0.78.0` (30-dic) |
| `wip-prueba-toque` | lo mismo que la anterior, sobre `wip-prueba-comun` y con el mismo core: **de aquí sale la APK**. No se mergea nunca | sí |
| `wip-prueba-comun` | la de mejoras y un commit que solo cambia el core (`pubspec.yaml` y `pubspec.lock`), por commit: `ff4c085`, de `wip-core-comun` | sí. De aquí salió la APK del 28-dic. No se mergea nunca |

El core ya tiene su tag (la `v0.77.0`, el 29-dic, y la `v0.78.0`, el 30): cuando Quim dé
por buena `wip-toque-a-toque`, se une a `wip-conocimiento-mejoras` y esta a `wip-conocimiento`.

## Decisiones en vigor

Además de las reglas del `CLAUDE.md` (Motor vs Disparadores, marca, textos,
variantes):

- **El servidor manda**: qué sale en Match, qué está abierto, las cuentas, las
  medallas, la racha, el premio y todo lo de los retos.
- **Leída = terminada**, y nada más. Lo leído se puede releer siempre.
- **Un «No» no es para siempre**: vuelve cuando se acaban las demás.
- **De una tapada no se sabe ni el título**: el servidor no lo manda.
- **Las medallas son logros**: los crea y los nombra el servidor, se celebran una vez y,
  al tocarlas, se abre Logros en ellas (`premio-racha-y-logros.md`).
- **El Menú es el de Norday Focus**, con lo propio en Ajustes (`menu-y-aviso.md`).
- **Nunca se pierde lo ganado**: ni lo que ya salía ni una medalla, aunque el tema
  crezca.
- **En pantalla nunca se dice «rama», «ruta» ni «nivel».**
- **Los retos están apagados** con un interruptor del servidor (`RETOS_ACTIVOS`)
  hasta que tengan su pantalla. El código, la bandeja y el freno se quedan: **no se
  borran** (`bandeja-y-freno.md`).
- **Las píldoras son abiertas**: casi todo es opcional y no hay un número fijo
  de tarjetas ni de dibujos. Una tarjeta que la app no entiende se salta
  (`la-pildora.md`).
- **Un dibujo quieto debajo de cada animación**, siempre.
- **Lo que se lee va en papel**: la portada, los titulares, los botones y el fin
  llevan la identidad; el texto de las tarjetas, Literata a 20 sobre un fondo
  liso del tono de cada identidad (`la-pildora.md`). Si no cabe, se ve y se baja
  con «Seguir leyendo». También el reto, en la píldora y en la bandeja.
- **«Aa» (cómo lo lees)**: dos ajustes y ni uno más, el tamaño (cinco pasos, de
  17 a 32) y el papel (a juego, claro, sepia u oscuro). Valen para todas las
  píldoras, el reto y la bandeja, **en ese móvil** (no van con la cuenta; cerrar
  sesión no los borra) y se suman a la letra del sistema (`la-pildora.md`).
- **Lo elegido en «¿Tú qué crees?» no sale del móvil**: ni se envía, ni se guarda, ni
  se mide. Se mide solo si se contestó.
- **Fallar no quita nada**, y Nori nunca está triste por ello.
- **La entrada, corta**: una pantalla para elegir la primera píldora, y ningún tema; el
  primer día, el aviso (tarjeta tras la primera píldora); desde el segundo, la identidad y
  «¿Cómo nos conociste?», nunca las dos juntas (`estructura-de-la-app.md`).
- **Al abrir no se espera a la red**: sale lo guardado y se pone al día por detrás
  (`sin-conexion.md`).
- **«¿Te acuerdas de esta idea?»**: sin nota, sin monedas y solo en el móvil. Caduca a
  los 7 días y **desaparece cuando se enciendan los retos** (`las-pestanas.md`).
- **La cola guarda lecturas y solo lecturas** (`cola-de-lecturas.md`), y en el móvil
  se guarda lo que está por leer (`sin-conexion.md`).
- **Solo español** en esta versión.
- **Funciona sin Habits y sin Focus**: misma cuenta, mismas monedas y mismo Nori.
- **La de prueba nunca habla con producción.**

## Falta, con su condición

En este orden:

1. **Las píldoras, en staging**: hecho el 30-dic. No van en este repo: las aprueba Quim en
   el suyo y se cargan con `importar-contenido` (`docs/despliegue.md` de `habitos-app`).
2. **Probarla a fondo en el móvil** (Quim, en marcha), con ellas dentro: la entrada con sus cuatro ganchos,
   Match con el dedo, una píldora entera, la Biblioteca, tocar una medalla y leer en modo
   avión; con mala red, que se abra al momento; al día siguiente de leer, «¿Te acuerdas
   de esta idea?»; después, las animaciones, el arranque y los bordes de la pantalla; y de
   Firebase, el diálogo del permiso tras la primera píldora, que llega un aviso y que se
   mide.
3. **Arreglar lo que salga**, de uno en uno.
4. **El core con su versión y su tag**, hecho (`v0.78.0`), y, con él, las mejoras a
   `wip-conocimiento` («Las ramas»). Sin eso la app no puede ir a `main`.
5. **La APK en release**: con la clave de subida y su cliente de Google
   (`variantes-y-entornos.md`). Mirar que R8 no se lleva nada (el audio y las
   animaciones, lo primero).
6. **`main`**: el PR de la app, con el sí de Quim. El del backend, hecho el 29-dic.
7. **Producción**: el servidor, hecho el 30-dic (V55, `docs/despliegue.md` de
   `habitos-app`). Faltan las píldoras: importar el contenido, con el sí de Quim, después
   de verlas bien en staging y antes de publicar.
8. **Play**: con el sí de Quim. La ficha, los gráficos, las capturas, la declaración
   de datos y la prueba cerrada, sin empezar.
9. **La voz, lo último.** El botón «Escuchar» está hecho y sale solo en las píldoras
   que traen audio. Falta, además, que suene con la pantalla apagada y sus controles
   en el bloqueo: parte nativa sin hacer (`escuchar.md`).

Sin fecha: **encender los retos**, cuando tengan su pantalla («Ponte a prueba»). Falta
un sitio desde el que llegar a ellos y decidir qué pasa con lo leído mientras estaban
apagados.

## Cómo ponerse con ella

1. **Entorno** (Windows, `C:\Dev\Conocimiento\conocimiento_app_mobile`): Flutter
   3.44.4. Para leer y programar, `wip-toque-a-toque`; para la APK,
   `wip-prueba-toque` («Las ramas»), con los dibujos de verdad
   (`docs/procedimientos/los-dibujos-propios.md`).
2. **Primera compilación**: `android/app/google-services.json`
   (`variantes-y-entornos.md`), `flutter pub get --enforce-lockfile` y
   `flutter gen-l10n`.
3. **Pruebas**: `dart format lib test`, `flutter analyze`, `flutter test`.
4. **En el móvil**: la APK `prueba` contra staging (`README.md`). Si `pub get` falla la
   primera vez tras cambiar el core: `git checkout -- pubspec.lock`, `flutter clean` y
   otra vez. También si termina con `Failed to parse … package_graph.json`.
5. **Cambiar el core**: `docs/procedimientos/tocar-el-paquete.md`.
