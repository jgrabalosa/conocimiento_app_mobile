# Las pestañas

El shell monta cada pestaña la primera vez que se visita y luego sigue viva;
`activa` dice cuál se ve. Todas recargan igual.

## Cómo recarga una pestaña

- **La primera vez**, al montarse: con rueda; si falla y no hay nada, `ErrorCarga`.
- **Después, sin rueda**, cuando sube `servicios.cambios` con la pestaña a la
  vista, y siempre que `activa` pasa de `false` a `true` (`didUpdateWidget`).
  Con `activa: false` no pide nada.
- Mientras llega lo nuevo se ve lo de antes; si falla, se queda lo de antes.
- **El contador:** `final vuelta = ++_vuelta;` antes de pedir y, tras el
  `await`, `if (!mounted || vuelta != _vuelta) return;`. Gana la última pedida.
- `ServiciosConocimiento` se coge una vez en `didChangeDependencies`; el oyente
  de `cambios` se quita en `dispose`.

## Hoy

Una sola llamada, `GET /hoy`. Además recarga al volver a primer plano y al tirar
hacia abajo (esta última avisa si falla). De arriba abajo:

1. Nori con su saludo (el primero que se cumpla: protegida ayer, freno, reto,
   retos, nada, hechas hoy, saludo).
2. La píldora (su portada en `CartelPildora`) o «Nada nuevo».
3. La bandeja. **Con el freno (`faltan > 0`) sube encima de la píldora.**
4. La racha y sus protectores.
5. La ruta en curso, si hay; al tocarla abre `RutaScreen` (`abrirRuta`).

El freno y los protectores los cuenta el servidor; la app no compara
`pendientes` con `limite`.

## Explorar

Dos llamadas a la vez, `GET /categorias` y `GET /rutas`; las rutas se juntan a
su rama por `ramaId`. Las ramas, por `orden`; las rutas, en el orden en que
vienen. Una ruta cuya rama no está en el catálogo no sale. Una rama sin rutas
dice `explorarRamaVacia`; sin ninguna ruta en ninguna, `EstadoVacio`. Recarga
como todas las pestañas. Tocar una ruta abre `RutaScreen`.

## La ruta

`RutaScreen` pide `GET /rutas/{id}` al abrir y cada vez que sube `cambios`
(misma recarga sin rueda y mismo contador), así que al volver de una píldora se
pone al día sola. Es una lista por niveles con su camino al lado: cada píldora
es un paso (`PasoRuta`: punto, relleno si está hecha, y el trozo de línea que
la une con las vecinas; la cabecera de cada nivel corta el camino).

**El candado lo pone el servidor.** `abierto`, `faltan` y el `estado` de cada
píldora vienen dados; la app no cuenta ni decide nada, solo lo pinta. Una
píldora ya leída sigue abierta aunque su nivel esté cerrado (`HECHA`, no
`BLOQUEADA`). Tocar una `bloqueada` avisa con el texto del candado de su nivel
y no abre nada; con lo demás, `abrirPildora`. Un 404 es que la ruta se ha
retirado: `EstadoVacio` con «Volver».

## Match

Una tarjeta con la portada de una píldora (`CartelPildora` a pantalla llena:
el color de su rama, el dibujo si lo hay y el gancho en grande) y dos caminos:
a la derecha, a «Para leer»; a la izquierda, no. **No abre la píldora ni gasta
nada: decidir es gratis.** Arriba, la ayuda y un botón «Para leer · n» (`n`, lo
que devuelve `GET /cola`) que abre `ParaLeerScreen`.

- **El servidor sortea** la siguiente (`GET /pildoras/siguiente`, solo de
  niveles abiertos): pedir dos veces puede dar dos distintas. Por eso **no se
  vuelve a pedir la tarjeta que se está viendo**: al volver a la pestaña o subir
  `cambios` solo se pide si no hay ninguna a la vista (vacío o error). La
  cuenta de «Para leer» sí se pide siempre.
- **Derecha:** `POST …/cola`. Bien: `avisarCambio()` y la siguiente. Mal: vuelve
  **la misma** tarjeta (con otra clave: la anterior ya «decidió») y un aviso.
  Repetir la petición con una que ya está no hace nada en el servidor.
- **Izquierda:** `descartar`; si falla se sigue sin decir nada (lo peor es que
  vuelva a salir). No llama a `avisarCambio()`: nada que se vea en otro sitio
  cambia. Si tampoco llega la siguiente, `ErrorCarga`.
- Una tarjeta decide una sola vez y mientras se manda no hay otra que tocar.
  Con «reducir movimiento» la tarjeta sale sin animación y el aviso llega igual.
- Sin tarjetas, `EstadoVacio`, con un botón a «Para leer» si la cola tiene algo.
- Sin red, no se decide: nada se guarda en el móvil para mandarlo luego.

## `ListaParaLeer`

Lo que se mandó a la derecha, la más antigua primero (`GET /cola`, al montarse
y cada vez que sube `cambios`, sin rueda después de la primera). La usan
`ParaLeerScreen` y la Biblioteca; con `ramaId` filtra aquí, sin pedir otra vez.
Tocar una fila abre la píldora. La `x` la quita (`quitarDeCola`) y el
`SnackBar` ofrece «Deshacer» (`ponerEnCola`); este guarda los servicios antes,
así que vale aunque la lista ya no esté montada. Un segundo toque mientras se
quita no hace nada; si falla, aviso y la fila sigue.

## `FilaPildora`

La fila común de una píldora en una lista (la ruta, «Para leer» y la
Biblioteca, después): icono y texto por estado, título a dos líneas, `conRama`
para anteponer la rama y `accion` a la derecha, que se toca sin disparar
`alTocar`. TalkBack lee título y estado como un solo botón.
