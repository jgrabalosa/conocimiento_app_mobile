# Norday Conocimiento — estado (23-dic-2026)

Aquí: en qué estado está, qué decisiones hay que respetar, qué falta y con qué
condición. Cuando la app quede en pausa, este fichero pasa a ser su
`CIERRE.md`, como en Norday Habits y Norday Focus.

## Estado

- App Android de píldoras: `com.norday.conocimiento`; la de prueba,
  `com.norday.conocimiento.prueba`, contra staging. Qué hace: `README.md`.
- **Programada entera en la rama `wip-conocimiento`** (1.0.0+1, core `v0.75.0`).
  `main` tiene la app de antes, sin nada de esto.
- **Rediseñada el 23-dic-2026**: Match y Biblioteca en lugar de Hoy, Explorar y las
  rutas, y los retos apagados. **Sin ver todavía en un móvil.** La APK de prueba
  que hay instalada (22-dic) es la de antes y no vale contra el backend nuevo.
- **Su backend** va en la rama `wip-conocimiento` de `habitos-app`, hasta la V54.
  Sin él la app no funciona; y sin píldoras cargadas (`importar-contenido`, en
  `docs/despliegue.md` de ese repo) no hay nada que enseñar.
- **Tests**: 49 ficheros `_test.dart` (701 tests, el 23-dic-2026);
  `flutter analyze` y `flutter test` en verde.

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
  borran**.
- **Las píldoras son abiertas**: casi todo es opcional y no hay un número fijo
  de tarjetas ni de dibujos. Una tarjeta que la app no entiende se salta
  (`la-pildora.md`).
- **Un dibujo quieto debajo de cada animación**, siempre.
- **Lo que se lee va en papel**: la portada, los titulares, los botones y el fin
  llevan la identidad; el texto de las tarjetas, Literata a 20 sobre un fondo
  liso del tono de cada identidad (`la-pildora.md`). Si no cabe, se ve y se baja
  con «Seguir leyendo». También el reto (en la píldora y en la bandeja): en
  papel, con la letra de lectura, y al comprobar la corrección sale a la vista
  sin tener que buscarla.
- **«Aa» (cómo lo lees)**: dos ajustes y ni uno más, el tamaño (cinco pasos, de
  17 a 32) y el papel (a juego, claro, sepia u oscuro). Valen para todas las
  píldoras, el reto y la bandeja, **en ese móvil** (no van con la cuenta; cerrar
  sesión no los borra) y se suman a la letra del sistema (`la-pildora.md`).
- **«¿Tú qué crees?» no sale del móvil**: ni se envía, ni se guarda, ni se mide.
- **Fallar no quita nada**, y Nori nunca está triste por ello.
- **La entrada, corta**: una pantalla para elegir temas; el primer día, el aviso
  (tarjeta tras la primera píldora);
  desde el segundo, la identidad y «¿Cómo nos conociste?», nunca las dos juntas
  (`estructura-de-la-app.md`).
- **La cola guarda lecturas y solo lecturas** (`cola-de-lecturas.md`), y en el móvil
  se guarda lo que está por leer (`sin-conexion.md`).
- **Solo español** en esta versión.
- **Funciona sin Habits y sin Focus**: misma cuenta, mismas monedas y mismo Nori.
- **La de prueba nunca habla con producción.**

## Pendiente, con su condición

1. **Staging**: desplegar el backend con la V54 y cargar las píldoras, **a la vez**
   que se instala la APK nueva: la de antes deja de funcionar.
2. **La APK de prueba en el móvil** (Quim; `README.md`): lo primero, la entrada con
   los temas, Match con el dedo, una píldora entera, la Biblioteca y leer en modo
   avión; después, la animación, el arranque y los bordes de la pantalla.
3. **Firebase**: las apps y el código, puestos (`variantes-y-entornos.md`). Falta
   verlo en el móvil: que llega un aviso y que se mide, y el diálogo del permiso
   tras la primera píldora (ya se pide). **Google**: el cliente de la clave de subida.
4. **La APK en release**: la clave de subida, y mirar que R8 no se lleva nada
   (el audio y las animaciones, lo primero).
5. **El arranque propio**, puesto como en Habits y Focus (Nori con el libro sobre
   terracota, la marca abajo). Falta verlo en el móvil.
6. **El audio con la pantalla apagada** y sus controles en el bloqueo: parte
   nativa sin hacer (`escuchar.md`).
7. **`main`**: un PR en cada repo (app, backend), con un sí por cada uno.
8. **El core `v0.74.0`** (la etiqueta «Conocimiento», las seis series y la categoría
   «Memoria»): puesto. Falta ver los logros en el móvil.
9. **Play**: la ficha, los gráficos, las capturas, la declaración de datos y la
   prueba cerrada. Nada empezado.
10. **Encender los retos**, cuando tengan su pantalla: falta un sitio desde el que
   llegar a ellos y decidir qué pasa con lo leído mientras estaban apagados.

## Cómo ponerse con ella

1. **Entorno** (Windows, `C:\Dev\Conocimiento\conocimiento_app_mobile`): Flutter
   3.44.4 y la rama `wip-conocimiento`.
2. **Primera compilación**: `flutter pub get --enforce-lockfile` y
   `flutter gen-l10n`.
3. **Pruebas**: `dart format lib test`, `flutter analyze`, `flutter test`.
4. **En el móvil**: la APK `prueba` contra staging (`README.md`).
5. **Cambiar el core**: `docs/procedimientos/tocar-el-paquete.md`.
