# Textos

Las reglas de cada sesión (sin literales, «monedas», `gen-l10n`) están en el
`CLAUDE.md`. Aquí, el detalle.

- **Dos catálogos**: lo de Conocimiento, en `lib/l10n/app_es.arb`
  (`AppLocalizations`); lo genérico, en los `core_*.arb` del paquete
  (`NordayCoreLocalizations`). No se duplican claves.
- **Solo español**: `MaterialApp` fija `Locale('es')`. El delegate del core hace
  falta igual, porque sus pantallas sacan de ahí sus textos. Otro idioma es un
  `app_<idioma>.arb`, quitar el `locale` fijo y tener las píldoras en ese idioma.
- **`registrarTextosConocimiento()` es obligatorio** (`TextosApp.registrar`): sin
  él, las pantallas del core le hablan de hábitos a un invitado.
- **Cómo se llama cada cosa** (en pantalla, «tema»): `las-pestanas.md`, «Las
  palabras».
- **Nori es chico**: «contento», «dormido». Habla en primera persona, corto y sin
  culpa: nunca «has fallado», nunca «todos los retos».
- **La persona, de tú y sin género** cuando se pueda.
- **«Cómo funciona»** (`ApartadoComoFunciona`) explica las reglas del servidor
  con sus cifras escritas a mano (las cuatro medallas, los protectores a los 3 y a
  los múltiplos de 7): si cambian en el servidor, se cambian aquí. Los apartados
  de los retos solo salen con `servicios.retosActivos`.
- **La identidad manda en la letra**: en Dulce lo que se lee va en Quicksand y la
  manuscrita queda para los nombres y los botones (del core).
- **Los textos de las píldoras no son de la app**: llegan del servidor en
  Markdown y se pintan tal cual (`texto_pildora.dart`; los enlaces no hacen nada).
- **Lo que manda el servidor en un error no se enseña**: se decide por su
  `motivo` y el texto es de aquí.
