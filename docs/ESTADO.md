# Norday Conocimiento — estado (25-dic-2026)

Aquí: en qué estado está, qué decisiones hay que respetar, qué falta y con qué
condición. Cuando la app quede en pausa, este fichero pasa a ser su
`CIERRE.md`, como en Norday Habits y Norday Focus.

## Hecho

- **La app, programada entera en la rama `wip-conocimiento`** (1.0.0+1): qué hace, en
  el `README.md`. `main` tiene la de antes, sin nada de esto. Nunca publicada.
- **Rediseñada del 22 al 23-dic-2026**: Match, Biblioteca, Nori y Menú; las medallas
  son logros; se lee sin conexión, y los retos, apagados.
- **Su backend**, en la rama `wip-conocimiento` de `habitos-app`, hasta la V55 (la V54
  es lo suyo; la V55, la seguridad de la cuenta, y va con Spring Boot 3.5.16).
- **Dos arreglos de la auditoría (25-dic)**: sin red, el segundo día se puede entrar
  (`sin-conexion.md`), y las preferencias quedan fuera de la copia de Android
  (`cuenta-invitado-conocimiento.md`).
- **Firebase** (avisos, medición y errores) y el arranque propio: el código, puesto.
- **Tests**: 50 ficheros `_test.dart`; 708 tests y `flutter analyze`, en verde el
  25-dic-2026.

**Lo que aún no se ha visto:** nada del rediseño se ha probado en un móvil. Ni la V54 ni
la V55 están desplegadas en ningún sitio: staging va por la V53 y producción, por la V51. La
APK de prueba instalada (22-dic) es la de antes: vale contra la V53 y **deja de
funcionar con la V54**, que quita los endpoints que pide.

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
- **La entrada, corta**: una pantalla para elegir temas; el primer día, el aviso
  (tarjeta tras la primera píldora); desde el segundo, la identidad y «¿Cómo nos
  conociste?», nunca las dos juntas (`estructura-de-la-app.md`).
- **La cola guarda lecturas y solo lecturas** (`cola-de-lecturas.md`), y en el móvil
  se guarda lo que está por leer (`sin-conexion.md`).
- **Solo español** en esta versión.
- **Funciona sin Habits y sin Focus**: misma cuenta, mismas monedas y mismo Nori.
- **La de prueba nunca habla con producción.**

## Falta, con su condición

En este orden:

1. **El core `v0.76.0`** en el `pubspec.yaml` (ya en `main` del core; falta su tag, de
   Quim): Apariencia deja elegir la identidad el primer día, que hoy sale vacía, y
   cambiar la contraseña no te echa.
2. **Staging con la V54, la V55 y la APK nueva, a la vez** (la instalada deja de funcionar).
   Desplegar y cargar las píldoras: `docs/despliegue.md` de `habitos-app`. Sin
   píldoras cargadas no hay nada que enseñar. Compilar la APK: `README.md`.
3. **Probarla en el móvil** (Quim): la entrada con los temas, Match con el dedo, una
   píldora entera, la Biblioteca, tocar una medalla y leer en modo avión; después, las
   animaciones, el arranque y los bordes de la pantalla; y de Firebase, el diálogo del
   permiso tras la primera píldora, que llega un aviso y que se mide.
4. **Las píldoras, de una en una**, después de lo anterior. No van en este repo.
5. **La APK en release**: con la clave de subida y su cliente de Google
   (`variantes-y-entornos.md`). Mirar que R8 no se lleva nada (el audio y las
   animaciones, lo primero).
6. **`main`**: un PR en cada repo (app y backend), con un sí de Quim por cada uno.
7. **Producción** (de la V52 a la V55, de una vez): con el sí de Quim, después de
   verla bien en staging y antes de publicar.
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
   3.44.4 y la rama `wip-conocimiento`.
2. **Primera compilación**: `android/app/google-services.json`
   (`variantes-y-entornos.md`), `flutter pub get --enforce-lockfile` y
   `flutter gen-l10n`.
3. **Pruebas**: `dart format lib test`, `flutter analyze`, `flutter test`.
4. **En el móvil**: la APK `prueba` contra staging (`README.md`).
5. **Cambiar el core**: `docs/procedimientos/tocar-el-paquete.md`.
