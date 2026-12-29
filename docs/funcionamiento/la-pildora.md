# La píldora

`PildoraScreen` (`lib/screens/pildora_screen.dart`) es una ruta por encima del
shell, abierta con `abrirPildora(context, id)` desde cualquier pestaña. Siempre por la
portada, también desde Match (Quim, 28-dic). Aquí deslizar de lado sí vale. `alLeerla`
avisa a quien la abrió de que se ha terminado.

## Fases

`cargando` → `error` (con «Reintentar», o «Esta aún no te ha salido» / el freno
si el servidor contesta 409) → `leyendo` → `enviando` → `reto` (si trae uno) →
`fin`; o `falloEnvio` («Probar otra vez»). La píldora se pide por
`servicios.copias` (`sin-conexion.md`). El servidor decide si se abre; la app no lo
calcula. Salir a medias no pregunta ni envía nada.

## Páginas

1. **Portada** (`PortadaPildora`): color de la rama, dibujo de la apertura si
   lo hay, tema y minutos, el gancho en grande, el título, los autores; debajo,
   Nori con la frase de la apertura. Sin apertura, sin Nori.
   **Ninguna portada sale vacía** (`DibujoPortada`, que usan también
   Match y la Biblioteca): sin dibujo, el mismo disco lleva el icono de
   su rama (`iconoDeRama(codigo)`: `mente` cerebro, `filosofia` templo, `finanzas` monedas,
   `productividad` diana, lo demás un libro; sin semántica). El disco es siempre claro
   (`discoDeRama`): la línea del dibujo sale oscura y sus rellenos no se borran. Un
   SVG que no se puede pintar sigue sin verse: `VisualPildora` lo oculta y no
   cae al icono.
2. **Contenido** (`PaginaContenido`): antetítulo, titular, dibujo y texto. El
   antetítulo, en el color de la rama a 7:1 sobre el papel; el titular, siempre
   en `headlineLarge` y en la tinta del papel, con dibujo y sin él. **Todas las
   tarjetas empiezan arriba**, a la misma altura (solo el cierre de Nori va en
   medio). Con una animación con marcas se cuenta toque a toque
   (`PaginaPorPasos`, «Toque a toque»).
3. **Final** (`PaginaFinal`): «Quédate con esto» sobre la rama y «Pruébalo hoy».
4. **Cierre**: Nori, si hay tarjeta `NORI_CIERRE`.

Todo lo opcional puede faltar. Un tipo que la app no conoce (`desconocida`) se
salta; el servidor puede ir por delante.

## Texto

`TextoTarjeta.leer`: una línea `### Antetítulo` y otra `## Titular` arriba; el
resto es Markdown. `TextoFinal.leer` aparta el párrafo `**Cómo aplicarlo hoy:**` y
todo lo que va detrás de `**De dónde sale:**`: qué viene de cada fuente, qué es nuestro
y los «ojo». Eso no se lee con la idea, sale en «De dónde sale» (`HojaFuentes`), encima
de las fuentes.

## El papel y la letra

La identidad manda en la **portada, los titulares, los botones y el fin**; lo
que se lee va en **papel**: Literata a 20, sobre un fondo liso del tono de cada
identidad. Dentro de las tarjetas no hay estrellas, tejados ni manuscrita.

- **`lib/theme/papel.dart`.** `tokens(context)` del core lee un valor global y no
  se puede cambiar para una sola pantalla, así que `EnPapel` (un
  `InheritedWidget`) lleva unos `TokensContextuales`, y **`tintas(context)`**
  da los del papel si lo hay por encima y, si no, `tokens(context)`. Todo lo que
  se ve dentro de una tarjeta (`paginas_pildora`, `texto_pildora`,
  `barra_segmentos`, `barra_escuchar`, `visual_animado`, `nori_dice`,
  `tarjeta_pregunta`, `opcion_respuesta`, `ColoresDibujo.pagina`,
  `colorDeRama`) pinta con `tintas`: **fuera de un papel nada cambia de color**.
  - `papelAJuego()`: los de la identidad equipada con otro `bg` y otro `text`
    (Profundidad `#0D1524` / `#E6E9EF`; Neotokyo+ `#120C1F` / `#ECE6F4`; Dulce
    `#FFFCF5` / `#38242F`), `textMuted` a 7:1, `successText`, `streakText` y
    `pointsText` a 4,5:1, y `success`, `primaryTrazo` y `aroVacio` a 3:1
    (`ajustarContraste`). `primary` y `tinta` son los de la identidad: los
    botones no cambian. **Un papel nuevo es otra entrada en `_papelDe`.**
  - `HojaPapel`: `EnPapel` + `Theme(AppTheme.deTema(papel))` + el color liso.
  - `CajaPapel` (`widgets/caja_papel.dart`): la caja de dentro del papel (el
    bocadillo de Nori, `SigoPensando`, la barra de «Escuchar»), con la forma de
    la identidad, `surface` y borde `aroVacio`. `SuperficieIdentidad` no conoce
    el papel; fuera de uno, `CajaPapel` es ella.
- **`lib/theme/letra_lectura.dart`**: el **único sitio con tamaños de lectura**.
  `LetraLectura(color, factor: 1)`: `cuerpo` 20 / 1,5; `mediana` 18 / 1,4 (lo que
  Nori dice, y las opciones de un reto); `nota` 15 / 1,4; `antetitulo` 15 en
  negrita / 1,3. Todo en Literata (regular, cursiva y negrita de verdad, en el
  `pubspec.yaml`), sin tracking, y crece con la letra del sistema. Un tamaño
  nuevo es otro `factor`. **No se pide por `GoogleFonts`.**
- **`TextoPildora`** escribe en `cuerpo`, con 16 entre párrafos y a la izquierda.
  Con un `estilo` de fuera (la idea del final, en la letra de titulares) la
  negrita sale con el fichero de su peso (`GoogleFonts.getFont(familia,
  textStyle: …)`): un `copyWith(fontWeight:)` sobre una letra de `google_fonts`
  cambia el número y sigue pintando el fichero regular.
- **Nori**: su frase de la portada y su cierre son texto de la píldora
  (`mediana`, `NoriDice(enLaPildora: true)`); lo que dice **fuera** (bandeja,
  freno) se queda en la letra de la identidad.
- **En la pantalla**: todas las tarjetas menos la portada van en `HojaPapel`, y
  los botones de abajo mientras se está en una de ellas. La portada, el fin y los
  errores siguen en `FondoIdentidad.conTexto()`, que con una tarjeta a la vista no se anima
  (`TickerMode`). `BarrasSistema` sigue al papel. La barra de «Escuchar» no se
  reinicia al pasar de la portada a una tarjeta (`GlobalKey`).
- **Con letra grande**, el dibujo de una tarjeta ocupa 0,55 del alto como mucho;
  con la letra del sistema (o la de «Aa») por encima de 1,3, 0,35. Se miden
  juntas: `escala del sistema × factor de «Aa»`.

### Tamaño y fondo («Aa»)

- **Qué es.** Un `IconButton` (`lectura_ajustes`, `lecturaAjustes`,
  `LucideIcons.aLargeSmall`) en la barra de arriba de las tarjetas, justo antes
  de guardar, y en la del reto, a la derecha del título. **No sale en la
  portada** ni en el fin. Abre `HojaLectura` (`widgets/hoja_lectura.dart`), un
  `showModalBottomSheet` **sin oscurecer** lo de detrás (se ve cambiar el texto
  mientras se elige) y que se cierra bajándola. Con letra grande, con scroll.
- **Los ajustes** (`services/ajustes_lectura.dart`, `estructura-de-la-app.md`):
  `paso` y `papel`. Se leen de `ServiciosConocimiento.lectura`; la pantalla
  escucha el notifier y se repinta en el sitio (el mismo `PageController` y los
  mismos `ConMas`: misma tarjeta, y el scroll se queda dentro de su extensión).
- **El tamaño**: el cuerpo, 17 · 20 · 23 · 27 · 32. El `factor` de `LetraLectura`
  es `cuerpo / 20` y lo llevan todos sus estilos. Llega por `EnPapel` (`factor`),
  que `HojaPapel` pone junto al papel: **`LetraLectura.en(context, color)`** lo
  lee; fuera de un papel es 1. (La bandeja, que lee el papel desde el estado y no
  desde un `context` de dentro, se lo pasa a mano.) El **titular** de la tarjeta,
  el enunciado del reto y el de «¿Tú qué crees?» usan `LetraLectura.titular`: el
  mayor entre el de hoy (su letra de identidad) y 1,2 veces el cuerpo, y solo con
  el factor por encima de 1 (de serie y más pequeña no cambia nada).
- **Los papeles** (`papelDe(Papel)` en `papel.dart`): `aJuego` es `papelAJuego()`;
  `claro` (`#FAF8F4` / `#1C1C1E` / `#4E4E54` / `#FFFFFF`), `sepia` (`#F3E8D2` /
  `#392D20` / `#55472F` / `#FBF3E2`) y `oscuro` (`#14161C` / `#E6E1D8` /
  `#B4AFA6` / `#22252E`), cada uno con `bg` / `text` / `textMuted` / `surface`; el
  resto, derivado igual que en `papelAJuego` y con los mismos mínimos (`_derivar`).
  `primary` y `tinta` son los de la identidad. Lo usan las tarjetas, el reto y la
  bandeja mientras se contesta; **la portada y el fin, no**. El color de la rama,
  los dibujos y las animaciones se recalculan con el papel (`tintas`). «Siguiente»
  lleva borde `aroVacio` si su relleno no llega a 3:1 sobre el papel.
- **La hoja**: título `lecturaAjustes`; **Tamaño**, dos botones de 48 («A» pequeña
  y grande; en el tope, el suyo se apaga; «Letra más pequeña», «Letra más grande»)
  con cinco puntos (`lecturaPaso`: «Tamaño 2 de 5»); **Fondo**, cuatro muestras del
  mismo ancho con «Aa» en Literata y su nombre (con letra grande, de dos en dos); la
  elegida, con borde de 2, un check y `selected`. Cada toque lee **el valor de
  ahora** del notifier, no el del fotograma: dos toques seguidos suman dos pasos.
- **Se mide** una vez, al cerrar, y solo si algo cambió respecto a cuando se abrió
  (`lectura_ajuste`).

### «Seguir leyendo» (`ConMas`)

`lib/widgets/con_mas.dart`: el scroll de una tarjeta, que avisa si hay más. Si no
cabe, el texto se funde con el papel en los últimos 80 y, donde ya
no queda texto a la vista (no tapa palabras), un botón
redondo de 48 (`pildora_hay_mas`, `lecturaHayMas`, `chevronDown`) baja lo que se ve
menos un renglón (de golpe con «reducir movimiento»). Desaparece al llegar
abajo y no sale si todo cabe; el último renglón queda por encima del fundido. Se
vuelve a mirar solo, por las notificaciones del scroll, al cambiar la ventana, la
letra o el contenido (el dibujo tarda). «Siguiente» no cambia. Lo usa también el
reto (T-355).

## Color

`colorDeRama` da el de la rama legible (4,5:1, o el `minimo` que se le pida)
sobre fondo y tarjetas de la identidad o del papel; `sobreRama` es la letra
encima. En el dibujo `currentColor` es el texto, `#D9663F` el acento de la rama
y `#27C76F` el acierto (`ColoresDibujo`).

## Los dibujos que se mueven

Una tarjeta (o la portada, la `NORI_APERTURA`) puede traer, además de
`visualSvg`, un `visualAnimado`: un Lottie como texto JSON, en la misma
respuesta (`VisualAnimado`, `lib/widgets/visual_animado.dart`). Va en bucle, con
un botón «Pausar» / «Mover». Sin `visualAnimado`, nada se mueve.

- **El SVG es obligatorio debajo:** es lo que se ve con «reducir movimiento» y
  si el JSON está roto. Sin `visualSvg` no hay animación, aunque venga.
- **Los colores son los de la identidad:** en el JSON, cada relleno y cada trazo
  dice su color con el nombre (`nm`): `texto`, `acento` o `exito`. La app los
  cambia al pintar (`ColoresDibujo`); lo que no lleve nombre se queda como venga.
- **Solo se mueve la que se ve:** `PortadaPildora` y `PaginaContenido` reciben
  `activa` (`_pagina` de la pantalla). Al pasar de tarjeta, también a medio
  arrastrar, se para; con otra ruta encima o la app en segundo plano, tampoco
  gasta. Quien pausa, pausa: al volver a la tarjeta empieza de nuevo y no se
  guarda nada.
- **«Reducir movimiento»:** sale el dibujo y el botón dice «Mover»; si se pulsa,
  se mueve.
- **JSON roto** (vacío, mal formado, sin capas, sin duración): sale el dibujo,
  sin botón y sin excepción.
- Sin `pumpAndSettle` en los tests donde haya una en marcha: no acaba nunca.

## Toque a toque

Una tarjeta de contenido cuya animación lleva las marcas `paso-1`, `paso-2`… y
**tantos párrafos como marcas** se cuenta de paso en paso: cada toque trae el
párrafo siguiente y el trozo de dibujo que le toca, que se para al acabar
(`TarjetaPorPasos`, `PaginaPorPasos` y `EscenaPorPasos`). No hay nada nuevo en la
API: sale todo del Lottie y del texto de siempre. Si no cuadran los números, si no
hay marcas o si el JSON está roto, es una tarjeta como las demás.

- **Se sigue tocando** en cualquier sitio de la tarjeta o con «Siguiente»; al
  acabar los pasos, pasa de página. «Anterior» deshace un paso, y sale ya contado.
  Deslizar cambia de tarjeta entera. Al volver a una, está donde se dejó; al llegar
  a ella desde atrás, empieza (`_seguir`, `_volver` y `_alAsentar`, en la pantalla).
  El segmento de la barra se llena por partes (`BarraSegmentos.ultimo`).
- **Al ritmo de su frase** (`RitmoPaso`, Quim, 28-dic: «va a destiempo»): el dibujo
  espera a que se empiece a leer y se frena para no acabar antes de que dé tiempo a
  leerla; como mucho, a la mitad de su velocidad. En el primero de la tarjeta casi no
  espera: aún no hay nada dibujado. Al tocar un juego, ni espera ni freno. Pasando
  deprisa, el paso de antes sale acabado, nunca a medias.
- **La página** ocupa todo el alto (`ConMas.llena`): titular, escena a todo el ancho,
  un punto por paso, la frase y una línea que dice qué se puede tocar. **La frase va
  pegada a su dibujo:** en un móvil alto, lo que sobra es aire, casi todo debajo de
  todo y algo entre el titular y el dibujo. Todas las frases ocupan su sitio, para que el dibujo no cambie de alto; con la
  letra muy grande, solo la de ahora.
- **La escena es siempre de noche, y de la misma** (`escenaDe`, `fondoEscena`): se
  dibuja para ese fondo, y las de código tapan con él. Si no es el del papel, va en un
  marco redondeado con margen (`_AltoEscena.margen`); si lo es (Profundidad, a juego), a
  sangre.
- **«Reducir movimiento»:** cada paso sale acabado, sin moverse.
- **Abrir una animación cuesta:** se hace una vez por tarjeta, y la siguiente se
  prepara a los 600 ms de llegar a una.

### Los juegos

Un juego es otro trozo de la misma animación: tocar una zona salta a él y arrastrar
elige el fotograma. Nada de código por píldora. Va en el propio Lottie, en un campo
`juego` de la raíz (uno por tarjeta), que `GuionDibujo.leer` entiende así:

```json
"juego": {
  "paso": 2,
  "dice": "Toca una marca.", "luego": "Prueba otra, o sigue.",
  "zonas": [{"x0": 10, "y0": 144, "x1": 120, "y1": 250, "tramo": "uno", "nombre": "La primera"}]
}
```

o, para arrastrar, `"dedo": {"tramo": "uno", "x0": 30, "x1": 330, "y0": 20, "y": 240,
"en": 0, "va": 0.55}` en lugar de `zonas`.

- Las medidas son las de la animación. `tramo` es el nombre de otra marca;
  `bucle-<marca>`, si la hay, es lo que se repite cuando acaba. `nombre` es lo que lee
  TalkBack: sin él, la zona no se anuncia.
- `dice` sale hasta que se juega; `luego`, después. **Jugar no es obligatorio.**
- En el paso del juego, un toque en el dibujo fuera de las zonas no pasa de paso hasta
  que se ha jugado.
- `dedo`: se coge por debajo de `y0`, y un dedo lo enseña una vez a la altura `y`, de
  `en` a `va` (de 0 a 1). Se queda con el gesto desde el primer toque (`_Dedo`): si no,
  arrastrar pasaría de tarjeta. TalkBack lo trata como una barra que se sube y se baja.
- Un juego mal escrito se queda fuera y la tarjeta se cuenta igual.

### Los dibujos hechos con código

Donde hay azar o cálculo (mil monedas que se sortean de verdad), el dibujo es una clase de
Flutter que lleva la app. Su animación no trae nada que ver: solo las marcas `paso-1`,
`paso-2`… y, en la raíz, cuál es (`DibujoPedido`):

```json
"dibujo": {"nombre": "moneda", "tarjeta": 1}
```

- **Dónde está el código:** en el paquete `norday_conocimiento_dibujos`, que aquí es un hueco
  vacío (`docs/procedimientos/los-dibujos-propios.md`). `dibujosPropios` da cada uno por su
  nombre, que no se cambia nunca.
- **En una versión que no lo lleve**, `TarjetaPorPasos.de` da `null` y `leerAnimacion` también:
  sale la tarjeta de siempre, con su dibujo quieto y todo el texto.
- **Uno por píldora** (`DibujosDePildora`, de la pantalla): lo que se hace en una tarjeta puede
  salir en otra. Lo tiene la que se ve; al cogerlo otra, la de antes se queda con una foto
  (`DibujoCompartido`).
- **`EscenaPropia`** le pasa el tiempo, el paso y el dedo. El dibujo dice si se queda el dedo
  (`baja`). También dice qué se puede hacer (`pista`): vacía, «Toca donde quieras para seguir».
  Si no quiere el dedo, el toque sigue, menos en dos casos, como en las de Lottie: con el juego
  sin empezar (fallar por poco no se lleva la tarjeta) y en los 0,7 s de después de jugar (si no,
  no se ve qué ha pasado). Quien no quiera jugar toca la frase o «Siguiente».
- **«Reducir movimiento»:** cada paso sale acabado; los juegos se mueven, porque los mueve el
  dedo.
- **TalkBack** no entra en estos juegos. El texto y «Siguiente», sí, y jugar no es obligatorio.

## ¿Tú qué crees?

Una tarjeta `PREGUNTA` (opcional, una por píldora) detrás de la portada: la
pregunta antes de contar nada. **No es un reto:** nadie pone nota (muchas sí tienen
una buena, y la cuenta la píldora), no da nada, se puede saltar y no sale del móvil.

- **Formato del texto** (`PreguntaPildora.de`): la pregunta (una o más líneas) y
  una línea `- opción | Autor` por opción (`| Autor` es opcional; el último `|`
  separa al autor). Sin espacio tras el guion no es opción. Lo que venga tras
  las opciones se ignora. Máximos: 200 la pregunta, 120 cada opción, 40 el autor.
  Las opciones no se barajan.
- **Qué se guarda:** `_pregunta`, `_elegida` y `_sigue` viven en el estado de la
  pantalla. Ni se guardan ni se envían; la lectura es la de siempre.
- **Un solo botón** (Quim, 29-dic): el de siempre, que dice «Saltar» mientras no se
  ha elegido y «Vamos a verlo» al elegir. Es el mismo widget, así que ni el foco ni
  TalkBack lo pierden. Se puede volver y cambiar: manda lo último y «¿Y ahora?»
  empieza de nuevo.
- **Al final**, si hay algo elegido, `SigoPensando` va entre la idea y
  «Pruébalo hoy».
- **Mal escrita** (sin pregunta o con menos de dos opciones) se salta como un
  tipo desconocido y no cuenta en la barra. Solo se usa la primera que se
  entienda.

## Lectura

Cada vez que se llega al final se envía una: con «Terminar» o cerrando con la ✕ la última
tarjeta ya contada (el «Atrás» del móvil no cuenta). Se crea una vez (`clave` y hora) y
los reintentos mandan la misma petición; un doble toque no envía dos. Mientras se pasa de
página, y en los primeros 0,6 s del final, los botones de abajo no hacen caso: si no, un
toque de más se salta una tarjeta o el final. Con mala red se esperan 4 s y la cola sigue. Va por la
cola (`docs/funcionamiento/cola-de-lecturas.md`): se guarda en el móvil y se
envía; si no llega, la píldora acaba en el fin «guardada».

La primera vez que se lee una (releer no cuenta) se apunta en el móvil su idea final
(`CopiasMovil.apuntarRecuerdo`), para «¿Te acuerdas de esta idea?» de otro día
(`las-pestanas.md`).

## El reto

Hoy no sale ninguno: los retos están apagados en el servidor
(`bandeja-y-freno.md`). Encendidos, al terminar la lectura sale el reto inmediato
(`TarjetaReto`, la misma pieza que usa la bandeja). Solo con la lectura aceptada; con `LecturaRechazada`, al fin
sin reto. El reto sale de `ResultadoLectura.retoInmediato` o, si no viene, del
de la píldora.

- **En papel y a la vista:** la fase `reto` va en `HojaPapel`, con el papel de «Aa»
  y las barras del sistema a juego, dentro de `ConMas` (si no cabe, sale el
  «Seguir leyendo»). El enunciado se queda en `headlineMedium`; las opciones,
  en `LetraLectura.mediana` (la elegida y la correcta, en negrita, con el sitio
  de la negrita ya reservado para que la caja no cambie de alto); la
  explicación, en `mediana` con interlineado 1,5, dentro de una `CajaPapel`; y
  «Correcta», «Tu respuesta», «Vuelve en…» y el tope, en `nota`. «Comprobar»
  sin elegir lleva su propio color apagado, a 4,5:1.
- **La corrección se ve sola:** al llegar la respuesta (o el aviso de «ya
  contestado» o de error), `TarjetaReto` baja el `Scrollable` que la contiene
  (`Scrollable.maybeOf`; sin él, nada) tras pintarla: si caben la corrección y
  el botón, hasta verlos; si no, con el principio de la corrección arriba. Si ya
  se veía todo, no se mueve. `AppMovimiento.medio`, o de golpe con «reducir
  movimiento». La misma pieza sirve a la bandeja.
- **Los logros se celebran al llegar al final**, no cuando contesta el
  servidor: `TarjetaReto` los entrega por `alGanarLogros` (antes de mirar
  `mounted`) y la pantalla los junta en un `LogrosPorCelebrar`, con los de la
  lectura. `_acabar` los celebra juntos, en el frame siguiente (el final ya se
  ve debajo). Si se cierra antes (la X en el reto), `dispose` llama a `cerrar()`
  y se celebran en una microtarea; una respuesta que llega con la pantalla ya
  cerrada también. Ninguno se repite (el reintento de «Probar otra vez»).
- **Las opciones se barajan** en pantalla cada vez, pero al servidor va siempre
  el **índice original**, y `correcta` también viene en índices originales.
- **La clave congela la opción:** desde el primer envío no se puede cambiar de
  opción (el servidor pudo recibirla aunque la respuesta se perdiera, y la misma
  clave con otra opción da 409). Los reintentos van con la misma clave.
- **Sin red no se corrige en el móvil:** la respuesta sigue marcada y se puede
  reintentar o «Dejarlo para luego». No se guarda nada para enviarlo después.
- **Pegado a la píldora:** si se deja, el reto ni se pierde ni va a la bandeja;
  una píldora `leida` con reto inmediato sin contestar se abre directamente en
  él, sin otra lectura («Releer la píldora» abre la portada).
- **El inmediato no vuelve:** su respuesta trae `vuelveEnDias: null` y no se
  dice nada. Si ya estaba contestado (409 `retoNoPendiente`) se dice y se sigue.

## El fin

`FinPildora`: Nori, lo ganado, cómo va su tema y dos botones: **«Otra»** (Match) y
**«Biblioteca»**.

- **Lo ganado** es la suma (`Premio.+`) de la lectura y del reto, si lo hay. Debajo,
  la racha: «3 días seguidos» (`fin_racha`); con un día solo no se dice.
- **Su tema**: todo viene en la respuesta de la lectura (`ResultadoLectura`), sin
  otra llamada. «Farolas 4/12» con su barra (`subtema`), cada medalla ganada ahora
  (`medallas`; al tocarla se abre Logros) y «Han salido píldoras nuevas de…» (`hanSalido`).
- **«Para que no se te olvide»** (`diasRetos`): solo con retos.
- **Completa** (`_completa`): leída y con la respuesta del servidor; si trae reto,
  contestado. Solo entonces se pregunta algo.
- **La tarjeta de los avisos** (`TarjetaAvisos`, «¿Te aviso mañana?»): con la
  píldora completa y `queToca == avisos` (sin preguntar y sin permiso, también el
  primer día). Se decide **antes** de pintar el fin (`_acabarCompleta`, tres
  décimas como mucho; si no se sabe, sin tarjeta) para que nada salte. Decidir
  solo mira el móvil: la hora, que es del servidor, va aparte y nunca la frena.
  `FinPildora.pregunta` la pone en lugar de los botones, con Nori más pequeño para
  que se vea sin bajar.
  - **«Sí, avísame»** (`avisos_si`): `pedirAvisos`. Concedido: si el aviso estaba
    apagado se enciende (`guardarAviso`) y el fin pasa al de siempre con
    «Apuntado» y la hora. Denegado: el fin de siempre, sin reproches.
  - **«Ahora no»** (`avisos_no`): el fin de siempre.
  - En los dos queda apuntado que ya se preguntó. Cerrar con la ✕ sin contestar
    **no** cuenta. Se mide `avisos_pregunta` (`si`, `denegado`, `no`).
  - En Android 12 o menos el permiso ya está dado: no se pregunta.
- **Preguntas de entrada** (una sola, y desde el segundo día): al pulsar un botón
  del fin, no antes, para que primero se vea lo ganado. Con la ✕ no se hacen. Un
  doble toque sale una vez. Ver `estructura-de-la-app.md`.
- **Guardada** (`_Final.guardada`): sin red la lectura queda en la cola y se llega
  al fin con Nori dormido, sin nada ganado y con los dos botones. «Probar otra vez»
  (`falloEnvio`) solo sale si no hay usuario o el móvil no pudo guardarla.
