# La cuenta de invitado en Conocimiento

La app se usa entera sin cuenta. Un móvil sin sesión abre la **bienvenida del
core** (`BienvenidaScreen`): «Continuar con Google», «Entrar con mi correo» y
«Empezar sin cuenta». Esta última crea un **invitado** (una cuenta sin correo en
el backend, guardada en el almacén seguro). Más tarde, «Guarda a Nori» la pasa a
una cuenta de verdad; si ya existe, junta lo de las dos.

## Cómo arranca

El orden de `comprobarSesion` está en `estructura-de-la-app.md`. Lo propio del
invitado:

- Si el móvil guarda uno, `ArranqueInvitado.intentar()` vuelve a entrar con él.
  Si falla (sin red, 5xx), la bienvenida.
- Si no lo hay, la bienvenida. **Nunca se crea un invitado solo.**
- **El invitado no elige identidad al entrar**: ve la de serie y se le ofrece
  después de su primer reto (`services/entrada.dart`). Con Google o correo la
  pide antes el core, si no tiene.

## Cerrar sesión

`cerrarSesion` (`services/arranque.dart`) lleva a la **bienvenida**, no al login.
Se abre desde «Mi cuenta» (`PerfilScreen`, del core). El invitado no tiene
«Cerrar sesión»: para él salir es perder la cuenta, y eso es borrar sus datos.

## Guardar la cuenta

«Guarda a Nori» sale en la pestaña Perfil (origen `perfil`) y en «Mi cuenta».
**No hay ninguna hoja que salte sola**, al contrario que en Focus. Al guardar, el
id puede ser el mismo (el invitado se convierte en cuenta) u otro (se juntó con
una que ya existía):

- La pantalla llama a `ServiciosConocimiento.avisarCuentaGuardada()`, **sin mirar
  `mounted`**: al juntarse, el core quita esa pantalla.
- `HomeShell` relee el usuario; con otro id, pasa las lecturas pendientes a la
  cuenta (`ColaLecturas.cambiarDueno`, ver `cola-de-lecturas.md`) y vuelve a
  montar las pestañas.

Tests: `arranque_test.dart`, `entrada_test.dart`,
`perfil_conocimiento_screen_test.dart`, `home_shell_test.dart` y
`cola_lecturas_test.dart`.
