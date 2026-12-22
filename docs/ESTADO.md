# Norday Conocimiento — estado (22-dic-2026)

Aquí: en qué estado está, qué decisiones hay que respetar, qué falta y con qué
condición. Cuando la app quede en pausa, este fichero pasa a ser su
`CIERRE.md`, como en Norday Habits y Norday Focus.

## Estado

- App Android de píldoras: `com.norday.conocimiento`; la de prueba,
  `com.norday.conocimiento.prueba`, contra staging. Qué hace: `README.md`.
- **Programada entera en la rama `wip-conocimiento`** (1.0.0+1, core `v0.73.0`).
  `main` tiene la app de antes, sin nada de esto.
- **Nadie la ha visto aún en un móvil.** Está probada con tests y pintada con
  las respuestas de un servidor de verdad en las tres identidades, pero ninguna
  APK de esta rama se ha compilado.
- **Su backend** va en la rama `wip-conocimiento` de `habitos-app` (V52 y V53),
  sin desplegar. Sin él la app no funciona; y sin píldoras cargadas
  (`importar-contenido`, en `docs/despliegue.md` de ese repo) «Tus ramas» sale
  vacía y no deja pasar.
- **Tests**: 38 ficheros `_test.dart` (491 tests, el 22-dic-2026);
  `flutter analyze` y `flutter test` en verde.

## Decisiones en vigor

Además de las reglas del `CLAUDE.md` (Motor vs Disparadores, marca, textos,
variantes):

- **El servidor manda**: el freno, los candados, qué reto vence, si una
  respuesta acierta, la racha y el premio.
- **Las píldoras son abiertas**: casi todo es opcional y no hay un número fijo
  de tarjetas ni de dibujos. Una tarjeta que la app no entiende se salta
  (`la-pildora.md`).
- **Un dibujo quieto debajo de cada animación**, siempre.
- **«¿Tú qué crees?» no sale del móvil**: ni se envía, ni se guarda, ni se mide.
- **Hecha = leída y con su reto inmediato contestado**, se acierte o no. Ese
  reto se queda pegado a su píldora y no va a la bandeja.
- **El freno es solo por retos atrasados**, nunca por los de hoy, y lo ya leído
  se abre siempre.
- **Match no gasta nada** y no abre la píldora.
- **Fallar no quita nada**, y Nori nunca está triste por ello.
- **La entrada, corta**: la identidad y «¿Cómo nos conociste?», después del
  primer reto (`estructura-de-la-app.md`).
- **La cola guarda lecturas y solo lecturas** (`cola-de-lecturas.md`).
- **Solo español** en esta versión.
- **Funciona sin Habits y sin Focus**: misma cuenta, mismas monedas y mismo Nori.
- **La de prueba nunca habla con producción.**

## Pendiente, con su condición

1. **Staging** (con el sí de Quim, dado el 22-dic): el backend de
   `wip-conocimiento` y las dos primeras píldoras.
2. **La APK de prueba en el móvil** (Quim; `README.md`): lo primero, la entrada,
   una píldora entera con su reto, la animación, el arranque y los bordes de la
   pantalla.
3. **Firebase y Google** (Quim crea las apps y los clientes; Claude, el código):
   sin ello no hay «Continuar con Google», avisos, Crashlytics ni medición
   (`variantes-y-entornos.md`).
4. **La APK en release**: la clave de subida, y mirar que R8 no se lleva nada
   (el audio y las animaciones, lo primero).
5. **El arranque propio**, como en Focus (Nori sobre un círculo del color de la
   app). El icono ya está; el arranque nativo es aún el fondo blanco de Flutter y
   después sale el común con Nori.
6. **El audio con la pantalla apagada** y sus controles en el bloqueo: parte
   nativa sin hacer (`escuchar.md`).
7. **`main`**: un PR en cada repo (app, backend), con un sí por cada uno.
8. **Un cambio pequeño en el core**: hecho en su rama `wip-logros-conocimiento`
   (la etiqueta «Conocimiento» en los logros comunes, los nombres de las seis
   series y la categoría «Memoria»). Falta su PR, un tag nuevo y subir aquí el
   `ref:`.
9. **Play**: la ficha, los gráficos, las capturas, la declaración de datos y la
   prueba cerrada. Nada empezado.
10. **Con datos de uso**: un reto acertado por primera vez a los 7 o 21 días
   vuelve a los 2; mirar si es lo que conviene.

## Cómo ponerse con ella

1. **Entorno** (Windows, `C:\Dev\Conocimiento\conocimiento_app_mobile`): Flutter
   3.44.4 y la rama `wip-conocimiento`.
2. **Primera compilación**: `flutter pub get --enforce-lockfile` y
   `flutter gen-l10n`.
3. **Pruebas**: `dart format lib test`, `flutter analyze`, `flutter test`.
4. **En el móvil**: la APK `prueba` contra staging (`README.md`).
5. **Cambiar el core**: `docs/procedimientos/tocar-el-paquete.md`.
