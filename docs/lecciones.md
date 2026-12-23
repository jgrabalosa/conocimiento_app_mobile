# Lecciones aprendidas

Errores que ya se cometieron una vez. No se vuelven a cometer. Las generales
están en el core y no se repiten: `metodo-de-trabajo.md` (cifras, prompts,
filtros vacíos, PowerShell, Git) y `flutter-y-tests.md` (Firebase en los tests,
tickers, semántica, `gen-l10n`). Las de Focus que también valen aquí, en su
`docs/lecciones.md`.

## Flutter y tests

- **Una pantalla con `Stack` y el fondo de la identidad lleva
  `fit: StackFit.expand`.** Sin eso, con poco contenido el fondo solo llegaba
  hasta donde acababa el texto (476 de 800 de alto). Se vio al pintar la app de
  verdad, no en los tests.
- **Un test del fondo se hace con poco contenido.** Con una lista larga pasaba
  también sin el arreglo: no demostraba nada.
- **En `testWidgets` no hay Firebase, red ni `getUsuarioLocal()`**: todo sale de
  `ServiciosConocimiento`; los tests usan `Montaje` y `ApiFalsa`
  (`test/montaje.dart`).
- **Nada de `pumpAndSettle` donde salen Nori, el fondo o una animación**: no
  acaba nunca. `asentar(tester)` o `pump` con duración.
- **Medir no necesita Firebase en los tests**: se cambia
  `AnalyticsConocimiento.enviarEvento` y se restaura en el `tearDown`. El aviso
  «no se registró…» en la salida de los demás tests es lo normal.
- **Un `Future.value()` creado en `setUp` no corre con el reloj del test**: lo que
  se cuelgue de él con `then` va por la zona de fuera y `pump` no lo mueve. Una
  cadena de envíos se crea al usarla (`CopiasMovil._turno`).
- **Los emojis de las ramas salen como un cuadrado al pintar en un test**: no
  hay fuente de emojis. No es un fallo de la app.

## Con el servidor

- **Qué frena lo dice `faltan`, nunca una cuenta de la app**: `limite` no es el
  mismo en la bandeja (8) que en el 409 (5).
- **La clave de un envío congela su contenido**: reintentar es la misma clave
  con el mismo cuerpo. Con otra opción, el servidor contesta 409.

## En el móvil

- **Los tres botones de Android llevan un velo oscuro si no se quita**
  (`barras_sistema.dart`): con gestos no se ve, y en los tests tampoco. Se mira
  en un móvil con botones.

- **Lo que solo falla en release no lo ve ningún test.** R8 borra lo que Android
  o una librería crean por su nombre: lleva regla en
  `android/app/proguard-rules.pro` (aún no existe: se crea con la primera). La
  APK `--profile` no pasa por R8; la release, sí.
