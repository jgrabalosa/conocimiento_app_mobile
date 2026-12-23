# Las pestañas

Match, Biblioteca y Nori, y el Menú al final de la barra. El shell monta cada
pestaña la primera vez que se visita y luego sigue viva; `activa` dice cuál se
ve. **El servidor manda**: qué sale, qué está abierto, las cuentas y las medallas
vienen dados; la app los pinta.

## Las palabras

En pantalla, **tema** (en el servidor, la rama) y dentro sus **temas pequeños**
(en el código, `Subtema`; en el servidor, la ruta), que se nombran por su título.
**Nunca se dice «rama», «ruta» ni «nivel»** (`textos_conocimiento_test.dart` lo
mira en todo el `.arb`).

## Match

`MatchScreen` (`GET /match`): una píldora en grande y qué hacer con ella.

- **Varias en la mano.** El servidor manda unas cuantas; con dos o menos se piden
  más, con `excluir` = las que ya tiene y las que se están enviando. Entre una y
  otra no se espera.
- **La carta** (`widgets/carta_match.dart`, `CartaMatch`): el dibujo sobre el
  color de su tema, «Farolas 3/12 · 4 min», el gancho, el libro y el autor. Con
  poco alto o la letra por encima de 1,5 se va el dibujo, y lo que no quepa se
  desliza. No sabe nada de red: decide una sola vez y avisa **al salir** de la
  pantalla.
- **Leer** (el botón principal y deslizar a la derecha): por leer
  (`ponerEnCola`) y se abre ya. **Luego** (sale hacia arriba, sin gesto): por
  leer, y la siguiente. **No** (y a la izquierda): `descartar`, y la siguiente.
- **Los envíos van de fondo y en orden** (`_mandar`): un «Deshacer» no adelanta a
  su «No». Si falla «Luego», la carta vuelve, con `matchErrorCola` arriba; si
  falla «No», no se dice nada (lo peor es que vuelva a salir).
- **«Deshacer»** está mientras lo último haya sido un «No»: sin reloj, para quien
  va despacio. Arriba y con su sitio reservado: un `SnackBar` taparía los botones.
- **«Solo Farolas ✕»** (`servicios.soloSubtema`, `verSolo`): se llega desde una
  tapada de la Biblioteca. No cambia «Tus temas».
- **Nunca se queda vacía:** cada `FinMatch` tiene su texto y su botón. Sin red,
  las guardadas en el móvil, si hay (`sin-conexion.md`).
- Empieza de cero con otros temas (`temasCambiados`) o con otro filtro. Con
  cualquier otro cambio (`cambios`) la mano sigue valiendo.

## Biblioteca

`BibliotecaScreen` (`GET /biblioteca`, por `CopiasMovil`): la colección entera.

- Arriba, **«Por leer»**: la fila de portadas, la más reciente primero. La **✕** de
  cada una la quita (`DELETE /pildoras/{id}/cola`): para el servidor es un «No»,
  así que vuelve a Match más adelante. Con «Deshacer», y sin ✕ si no hay conexión.
- Por tema, cada uno de los suyos (`ColeccionSubtema`): «4/12», la barra, las
  medallas con las píldoras que pide cada una (bronce, plata, oro y diamante, las
  del core), las suyas con portada y título, y las **tapadas** (`CeldaTapada`,
  un «?» de 48). De una tapada el servidor **no manda ni el título**.
- **Filtros:** Todas · Por leer · Leídas · Guardadas, y por tema si hay más de
  uno. Con uno puesto salen solo las que cumplen, también las de lo apagado, sin
  medallas ni tapadas.
- **Lo de los temas apagados o retirados**, al final y plegado, solo si tiene
  algo.
- **Tocar una tapada** (`hoja_tapada.dart`) dice cómo se consigue; el botón lleva
  a Match solo con los de ahí.
- Recarga sin rueda al subir `cambios` si se ve y, si no, al volver a ella. Si
  falla, se queda lo que había.

## «Tus temas»

`mostrarHojaTemas` (`widgets/hoja_temas.dart`), desde Match y la Biblioteca. El
mismo `SelectorTemas` que la entrada. Tocar un tema enciende o apaga los suyos;
al menos uno encendido. Se guarda con «Listo», y lo que viaja es **lo apagado**
(`PUT /temas`). Un fallo se dice dentro de la hoja. Al guardar, `avisarTemas()`.

## Nori

Es una pestaña: `MascotaScreen` del core con `embebida`, `activa`, `disenoZona`,
`alCambiarHojaAbierta` y las dos `AyudaCampo`. Su texto en la barra es el nombre
que le puso el usuario (`nombreMascotaNotifier`; vacío o en blanco, «Nori»).
Detrás de la barra de estado se pinta `PaletaCuarto.techo` (crema) y los iconos
van oscuros (`FranjaBarraEstado`).

- **Con una hoja abierta** (despensa, armario) la barra se esconde
  (`_barraEscondible`; `extendBody`, `resizeToAvoidBottomInset: false` y
  `SafeArea(bottom: false)`) para que la hoja llegue hasta abajo. «Atrás» la
  cierra la propia hoja (su `PopScope`); el shell no hace nada ese toque
  (`_hojaCerradaAhora`). Al irse de la pestaña, la hoja se cierra sola y la
  barra vuelve.
- Ir con Nori desde cualquier sitio: `pedirPestana(PestanaConocimiento.nori)`
  (`alIrANori` de Tienda y Apariencia). Sin red, el cuarto enseña su propio error.

## Lo que se nota

Una vibración corta (`lightImpact`) al decidir en Match, con el dedo o con el
botón, y al acertar un reto, que además da un brinco (`Brinco`,
`lib/widgets/brinco.dart`: salta cuando cambia su `senal`, y si está tapado espera
a verse). Nada más: ni sonidos ni confeti. Con «reducir movimiento» no se mueve,
pero la vibración llega.
