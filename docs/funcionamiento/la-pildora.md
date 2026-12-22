# La píldora

`PildoraScreen` (`lib/screens/pildora_screen.dart`) es una ruta por encima del
shell, abierta con `abrirPildora(context, id)` desde cualquier pestaña. Aquí
deslizar de lado sí vale.

## Fases

`cargando` → `error` (con «Reintentar», o aviso de nivel cerrado / bandeja
llena si el servidor contesta 409) → `leyendo` → `enviando` → `fin` o
`falloEnvio` («Probar otra vez»). El servidor decide si se abre; la app no lo
calcula. Salir a medias no pregunta ni envía nada.

## Páginas

1. **Portada** (`PortadaPildora`): color de la rama, dibujo de la apertura si
   lo hay, rama y minutos, el gancho en grande, el título, los autores; debajo,
   Nori con la frase de la apertura. Sin apertura, sin Nori.
   **Ninguna portada sale vacía** (`DibujoPortada`, que usan también
   `CartelPildora` y `CartelRuta`): sin dibujo, el mismo disco lleva el icono de
   su rama (`iconoDeRama(codigo)`: `mente` cerebro, `filosofia` templo,
   `productividad` diana, lo demás un libro; en `sobreRama`, sin semántica). Un
   SVG que no se puede pintar sigue sin verse: `VisualPildora` lo oculta y no
   cae al icono.
2. **Contenido** (`PaginaContenido`): antetítulo, titular, dibujo y texto. Sin
   dibujo, el titular va grande y en el color de la rama.
3. **Final** (`PaginaFinal`): «Quédate con esto» sobre la rama y «Pruébalo hoy».
4. **Cierre**: Nori, si hay tarjeta `NORI_CIERRE`.

Todo lo opcional puede faltar. Un tipo que la app no conoce (`desconocida`) se
salta; el servidor puede ir por delante.

## Texto

`TextoTarjeta.leer`: una línea `### Antetítulo` y otra `## Titular` arriba; el
resto es Markdown. `TextoFinal.leer` aparta el párrafo `**Cómo aplicarlo hoy:**`.

## Color

`colorDeRama` da el de la rama legible (4,5:1) sobre fondo y tarjetas de la
identidad; `sobreRama` es la letra encima. En el dibujo `currentColor` es el
texto, `#D9663F` el acento de la rama y `#27C76F` el acierto (`ColoresDibujo`).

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

## ¿Tú qué crees?

Una tarjeta `PREGUNTA` (opcional, una por píldora) detrás de la portada: la
pregunta antes de contar nada. **No es un reto:** no hay respuesta buena, no da
nada, se puede saltar y no sale del móvil.

- **Formato del texto** (`PreguntaPildora.de`): la pregunta (una o más líneas) y
  una línea `- opción | Autor` por opción (`| Autor` es opcional; el último `|`
  separa al autor). Sin espacio tras el guion no es opción. Lo que venga tras
  las opciones se ignora. Máximos: 200 la pregunta, 120 cada opción, 40 el autor.
  Las opciones no se barajan.
- **Qué se guarda:** `_pregunta`, `_elegida` y `_sigue` viven en el estado de la
  pantalla. Ni se guardan ni se envían; la lectura es la de siempre.
- **Pasar sin elegir** vale, igual que «Saltar» (que además borra lo elegido).
  Se puede volver y cambiar: manda lo último y «¿Sigues ahí?» empieza de nuevo.
- **Al final**, si hay algo elegido, `SigoPensando` va entre la idea y
  «Pruébalo hoy».
- **Mal escrita** (sin pregunta o con menos de dos opciones) se salta como un
  tipo desconocido y no cuenta en la barra. Solo se usa la primera que se
  entienda.

## Lectura

Cada vez que se llega al final se envía una. Se crea una vez (`clave` y hora) y
los reintentos mandan la misma petición; un doble toque no envía dos. Va por la
cola (`docs/funcionamiento/cola-de-lecturas.md`): se guarda en el móvil y se
envía; si no llega, la píldora acaba en el fin «guardada».

## El reto

Al terminar la lectura sale el reto inmediato (`TarjetaReto`, la misma pieza que
usará la bandeja). Solo con la lectura aceptada; con `LecturaRechazada`, al fin
sin reto. El reto sale de `ResultadoLectura.retoInmediato` o, si no viene, del
de la píldora.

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

`FinPildora`: Nori, lo ganado, «Para que no se te olvide», «Siguiente píldora» y
«Volver a Hoy».

- **Lo ganado** es la suma (`Premio.+`) de la lectura y del reto.
- **Los días** de «Para que no se te olvide» vienen del servidor en
  `diasRetos` al enviar la lectura (`[]` al releer: no se dice nada).
- **La siguiente** es la `siguiente` de `GET /hoy`, pedida al llegar al fin; sin
  red, sin más píldoras o si es esta misma, el botón no sale.
- **La tarjeta de los avisos** (`TarjetaAvisos`): solo con `_Final.hecha` y
  `queToca == avisos` (sin preguntar y sin permiso, también el primer día). Se
  mira al llegar la corrección (`_mirarAvisos`) y se decide **antes** de pintar el
  fin (`_acabarHecha`, tres décimas como mucho; si no se sabe, sin tarjeta) para
  que nada salte. Decidir solo mira el móvil: la hora, que es del servidor, va
  aparte y nunca la frena. `FinPildora.pregunta` la pone en lugar
  de la agenda y los botones, con el título `finMananaTitulo` (o `finHecha` si
  ningún reto vuelve mañana), lo ganado y «¿Te aviso cuando toque?» con la hora de
  `GET /aviso` (sin ella, `avisosTextoSinHora`).
  - **«Sí, avísame»** (`avisos_si`): `pedirAvisos`. Concedido: si el aviso estaba
    apagado se enciende (`guardarAviso`) y el fin pasa al de siempre con
    «Apuntado» y la hora. Denegado: el fin de siempre, sin reproches.
  - **«Ahora no»** (`avisos_no`): el fin de siempre.
  - En los dos queda apuntado que ya se preguntó. Cerrar con la ✕ sin contestar
    **no** cuenta. Se mide `avisos_pregunta` (`si`, `denegado`, `no`).
  - En Android 12 o menos el permiso ya está dado: no se pregunta.
- **Preguntas de entrada** (identidad o «¿Cómo nos conociste?», una sola, y desde
  el segundo día): solo con el reto contestado y al pulsar un botón del fin, no
  antes, para que primero se vea lo ganado. Con la ✕ o dejando el reto no se
  hacen. Un doble toque sale una vez. Ver `estructura-de-la-app.md`.
- **Guardada** (`_Final.guardada`): sin red la lectura queda en la cola y se
  llega al fin con Nori dormida, sin reto ni nada ganado y solo «Volver a Hoy».
  El reto espera pegado a la píldora. «Probar otra vez» (`falloEnvio`) solo sale
  si no hay usuario o el móvil no pudo guardarla.
