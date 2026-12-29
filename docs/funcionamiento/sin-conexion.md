# Leer sin conexión

`CopiasMovil` (`lib/services/copias_movil.dart`) guarda en el móvil la última
Biblioteca que se vio y, enteras, **las píldoras que se tienen por leer**: texto,
dibujos y animaciones. El audio, no.

## La regla

**Manda el servidor, pero no se le espera con lo guardado delante**. Las
pantallas piden la Biblioteca y las píldoras por `servicios.copias`, nunca por
`servicios.api`.

- **Al abrir la app**, quien ya entró no espera: la versión mínima, la identidad y haber
  entrado ya salen del móvil, y se ponen al día por detrás
  (`estructura-de-la-app.md`).
- **Biblioteca**: sale la copia (`ultimaBiblioteca`) y se cambia sola al contestar
  el servidor. Mientras tanto no se dice nada y no hay ✕ en «Por leer».
- **Una píldora guardada**: si el servidor no contesta en 1,5 s
  (`CopiasMovil.ventaja`), su copia; lo que llegue después la renueva.
- Si no se llega al servidor (`esSinRed`), la copia, y se dice. Un 409 o un 404 no
  los tapa ninguna copia.

## Qué se guarda y dónde

Ficheros en la carpeta de soporte de la app (`path_provider`), en `sin_conexion/`,
con el JSON tal como llegó: `u<usuario>_biblioteca.json` y
`u<usuario>_p<id>_v<version>.json`. No en `SharedPreferences`: una píldora con sus
animaciones puede pesar cientos de KB. Se escribe en un `.tmp` y se le cambia el
nombre, para no dejar una a medias.

- **Treinta como mucho** (`tope`), las últimas que se pusieron por leer.
- Se baja lo que falta, se renueva lo que cambia de `version` y se borra lo que ya
  no está por leer: siempre a partir de una Biblioteca recién leída
  (`_ponerAlDia`).
- **Cuándo:** al ver la Biblioteca; diez segundos después de un cambio
  (`hayCambios`: en Match se deciden varias seguidas); al esconderse la app, si
  había algo a la espera; y al entrar. Además, al abrir una sin leer se guarda.
- Un 404 borra su copia. Cerrar sesión lo borra todo, y también borrar la cuenta o
  que el servidor deje de admitir la sesión (un 401: puede que la cuenta ya no exista); al
  entrar otra cuenta, lo de las demás.
- Todo va en fila (`_enTurno`) y **nunca rompe lo que se está haciendo**: con el
  disco lleno, se sigue sin copia.

## Qué se ve sin red

- **Al abrir la app**: si esa cuenta ya entró una vez, se pasa sin preguntar
  (`conocimiento_ha_entrado_<id>`, `PortalConocimiento`), con lo último que se supo
  de los retos (`conocimiento_retos_activos_<id>`). Se apunta al abrir, si ya no es
  nuevo, y el primer día, al elegir la primera píldora.
- **Biblioteca**: la última, con `bibliotecaSinConexion`. Lo acabado sin red sale
  ya como leído (`Biblioteca.conLeidas`, con lo que hay en `ColaLecturas`).
- **La píldora**: su copia; al acabar, la lectura va a la cola
  (`cola-de-lecturas.md`). De una sin copia, que no hay conexión.
- **Match**: dice que necesita conexión y manda a las guardadas. Si solo tarda, a
  los 4 s ofrece las guardadas y sigue esperando.

## La idea de otro día

`u<usuario>_recuerdo.json` guarda la frase final de la última píldora leída
(`Recuerdo`), para «¿Te acuerdas de esta idea?» (`las-pestanas.md`). Solo vive en el
móvil.
