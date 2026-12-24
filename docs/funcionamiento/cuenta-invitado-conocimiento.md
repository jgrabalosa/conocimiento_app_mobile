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
  al acabar una píldora, desde el segundo día (`services/entrada.dart`). Con Google o correo la
  pide antes el core, si no tiene.

## Cerrar sesión

`cerrarSesion` (`services/arranque.dart`) lleva a la **bienvenida**, no al login.
Se abre desde «Perfil» del Menú (`PerfilScreen`, del core). El invitado no tiene
«Cerrar sesión»: para él salir es perder la cuenta, y eso es borrar sus datos.
Al cerrar se borra lo guardado para leer sin conexión (`sin-conexion.md`).

## Guardar la cuenta

«Guarda a Nori» sale en el Menú (origen `perfil`, el de siempre), en «Perfil» y,
**solo a invitados y dos veces, cuando ya tienen algo que guardar**, al salir del
fin de una píldora completa: con **3 días de racha** (origen `racha_3`,
cuando gana su primer protector) y con **7** (`racha_7`). Lo decide `queToca`
(`Peticion.guardar`, ver `estructura-de-la-app.md`), una sola cosa por salida y
después de los avisos. Si la racha llega a 7 sin que haya salido la de 3 (sin red
aquel día), sale la de 7 y no hay más. Con «Más tarde» no pasa nada: queda la
segunda y, después, solo el Menú. Lo ofrecido se apunta **por usuario** y por día
(`conocimiento_guardar_<id>`, antes de abrir la hoja: también cuenta cerrarla sin
elegir).

La racha viene en la respuesta de la lectura (`ResultadoLectura.racha`); sin ella
(sin red) no se ofrece nada que dependa de la racha.

Todo pasa por `ServiciosConocimiento.guardarNori(context, origen:)`
(`services/guardar_nori.dart`, falseable en `Montaje`). **El texto de la hoja**
depende del origen: el core lee `TextosApp.invitadoGuardar`, y esta app lo
registra para que devuelva `guardarRacha3`, `guardarRacha7` o el de siempre según
`origenGuardarAbierto`, una variable puesta mientras la hoja está abierta y
quitada al cerrarse (también si falla). El core no se toca.

Al guardar, el id puede ser el mismo (el invitado se convierte en cuenta) u otro
(se juntó con una que ya existía):

- `guardarNori` llama a `ServiciosConocimiento.avisarCuentaGuardada()`, **sin
  mirar `mounted`**: al juntarse, el core quita todas las pantallas, y entonces
  `_salir` no navega a ningún sitio.
- `HomeShell` relee el usuario; con otro id, pasa las lecturas pendientes a la
  cuenta (`ColaLecturas.cambiarDueno`, ver `cola-de-lecturas.md`) y vuelve a
  montar las pestañas.

Tests: `arranque_test.dart`, `entrada_test.dart`,
`menu_conocimiento_test.dart`, `home_shell_test.dart` y
`cola_lecturas_test.dart`.

## Copia de Android

Las preferencias y el almacén seguro **no van en la copia de Android**, como en
Norday Habits: `android/app/src/main/res/xml/copia_android_12.xml` y
`copia_android_antiguo.xml`. Test: `copia_android_test.dart`.
