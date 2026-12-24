# Leer sin conexión

`CopiasMovil` (`lib/services/copias_movil.dart`) guarda en el móvil la última
Biblioteca que se vio y, enteras, **las píldoras que se tienen por leer**: texto,
dibujos y animaciones. El audio, no.

## La regla

**Con red manda siempre el servidor.** Las pantallas piden la Biblioteca y las
píldoras por `servicios.copias`, nunca por `servicios.api`; la copia solo sale si
no se llega a él (`esSinRed`). Un 409 o un 404 no los tapa ninguna copia.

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
- Un 404 borra su copia. Cerrar sesión lo borra todo; al entrar otra cuenta, lo
  de las demás.
- Todo va en fila (`_enTurno`) y **nunca rompe lo que se está haciendo**: con el
  disco lleno, se sigue sin copia.

## Qué se ve sin red

- **Al abrir la app**: si esa cuenta ya entró una vez, se pasa
  (`conocimiento_ha_entrado_<id>`, `PortalConocimiento`). Se apunta al abrir con los temas
  ya elegidos y, el primer día, al elegirlos.
- **Biblioteca**: la última, con `bibliotecaSinConexion`. Lo acabado sin red sale
  ya como leído (`Biblioteca.conLeidas`, con lo que hay en `ColaLecturas`).
- **La píldora**: su copia; al acabar, la lectura va a la cola
  (`cola-de-lecturas.md`). De una sin copia, que no hay conexión.
- **Match**: dice que necesita conexión y manda a las guardadas.
