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

## `FilaPildora`

La fila común de una píldora en una lista (la ruta ahora; «Para leer» y la
Biblioteca, después): icono y texto por estado, título a dos líneas, `conRama`
para anteponer la rama y `accion` a la derecha, que se toca sin disparar
`alTocar`. TalkBack lee título y estado como un solo botón.
