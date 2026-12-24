# Escuchar una píldora

Algunas píldoras traen `audioUrl` (un MP3) y `audioSegundos`. Con ellas, la
cabecera de cada tarjeta lleva el botón «Escuchar» (`pildora_escuchar`) y, al
tocarlo, sale la `BarraEscuchar` (`pildora_audio`) entre las páginas y los
botones de abajo: play, la barra de tiempo, la velocidad (1, 1,25, 1,5 y 2) y
cerrar. Sin audio, o con la url en blanco, no hay botón.

- **La barra es dueña del reproductor**: lo pide a `nuevoReproductor()` de
  `ServiciosConocimiento`, suena al aparecer y lo cierra al desaparecer. Es una
  sola, fuera del `PageView`: pasar de tarjeta no la toca.
- **Acabar el audio es lo mismo que «Terminar»**: llama a `_terminar`, con la
  misma lectura, cola, premio y reto. Si la fase ya no es `leyendo`, no hace
  nada: así acabar y pulsar «Terminar» a la vez mandan una sola lectura.
- Terminar, pasar al reto o salir de la pantalla quitan la barra y callan el
  audio. Al releer, empieza cerrada.
- **Solo en primer plano**: al salir de la app o apagarse la pantalla se
  pausa (`AppLifecycleListener`), y al volver no arranca sola. Que siga con la
  pantalla apagada y con controles en el bloqueo es una tarea nativa aparte.
- Se pide el foco del audio (`AudioContextConfig`): la música de otra app calla.
- Sin red al cargar o a mitad, `fallo`; el botón de play vuelve a intentarlo
  por donde iba.

## Por mirar en un móvil

- Si otra app se queda con el sonido, la barra puede seguir diciendo que suena.
- Que suene un MP3 de verdad en la APK release (R8).
