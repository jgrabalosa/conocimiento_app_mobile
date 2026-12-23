# La bandeja y el freno

Los retos que hoy toca repasar, uno detrás de otro, y lo que pasa cuando hay
demasiados atrasados.

> **Apagado.** El servidor tiene los retos apagados (`RETOS_ACTIVOS`): la bandeja
> sale vacía, nunca hay freno y ninguna píldora trae reto. El código se queda, para
> cuando tengan su pantalla; hoy no hay ningún botón que lleve a la bandeja. Lo
> dice `TemasUsuario.retosActivos` (`servicios.retosActivos`), que solo decide si
> «Cómo funciona» habla de ellos. Lo que sigue es cómo va encendido.

## De dónde salen las cifras

- `GET /bandeja`: `limite`, `pendientes`, `atrasados`, `faltan` y `retos` (los
  que dé el servidor, hasta ocho, los más antiguos primero).
- `POST /retos/{id}/respuestas`: además, `faltan` y `pendientes`.
- 409 `BANDEJA_LLENA`: `pendientes`, `limite` y `faltan` (en
  `ErrorConocimiento`; `faltan` es `null` si no viene).
- Un campo que falta vale 0.

## Quién decide

El servidor. **Cuántos faltan lo dice `faltan`**: `faltan > 0` es «el freno está
puesto». La app no escribe ningún límite ni compara `pendientes` con `limite`
(no es el mismo en todas las respuestas). Los retos de hoy no frenan: solo los
atrasados. Se quita contestando, se acierte o no.

## Dónde no está el reto inmediato

El reto inmediato de una píldora recién leída no sale en la bandeja: se queda
pegado a su píldora (`la-pildora.md`) hasta que se contesta.

## La pantalla

`BandejaScreen` (`abrirBandeja`): pide la bandeja al abrir; sin red no enseña
preguntas. Cada reto usa `TarjetaReto` sin «dejarlo» (para salir está atrás; lo
contestado ya está en el servidor). Al acabar, resumen con Nori (nunca triste) y
lo ganado. Los logros de los retos se juntan (`LogrosPorCelebrar`) y se
celebran al pasar del último, al salir el resumen; si se sale antes, al cerrar
la pantalla. Mientras se contesta, la pantalla va en papel (`HojaPapel`, barras
del sistema a juego) y dentro de `ConMas` (uno por reto, que empieza arriba);
el resumen, el freno y los errores siguen con el fondo de la identidad. El
origen («De «…» · leída ayer») va en `LetraLectura.nota`. Al comprobar, la
corrección se ve sola (`la-pildora.md`, «El reto»). «Quedan más» usa el mismo
objeto. Si la última respuesta trae `pendientes > 0`, «Quedan más» vuelve a
pedir la bandeja.

## La vuelta desde el freno

`abrirPildora` puede recibir el 409 en cualquier momento: `VistaFreno` lo
enseña con las cifras del servidor. «Vamos a por ellos» abre la bandeja y, **al
volver, la píldora se pide otra vez sola**: si ya se puede, se abre; si no,
sigue el freno con las cifras nuevas.
