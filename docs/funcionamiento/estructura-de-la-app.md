# Estructura de la app

## Arranque y portal
`main()` fija `ApiServiceCore.appId = 'conocimiento'`, llama a
`registrarTextosConocimiento()` (`TextosApp.registrar`: **obligatorio**, si no el
core habla de hábitos a un invitado), monta `ServiciosConocimiento` bajo
`AmbitoConocimiento` y arranca con `SplashScreen`.

`comprobarSesion` (`services/arranque.dart`) mira, en este orden: 1) si la
versión instalada está por debajo de la mínima (`actualizar`: se bloquea);
2) si había sesión y ya no vale (`caducada`: al login con el aviso); 3) la
sesión local con `ApiServiceCore.getUsuarioLocal()` — el token va cifrado en el
almacén seguro, así que solo lo da el core, nunca `SharedPreferences`; 4) el
invitado que guarda el móvil (`ArranqueInvitado`), que entra solo. Sin nada de
eso, la bienvenida del core (Google, correo o «Empezar sin cuenta»).

Con sesión entra `PortalConocimiento`: pide `api.preferencias()` una sola vez
(otra en «Reintentar»). Con una rama en `QUIERE` va a `HomeShell`; sin ninguna,
a `RamasScreen` («Tus ramas»), que acaba en `HomeShell`. Lo decide el backend,
no un dato local.

## La entrada corta
Bienvenida → tus ramas → la primera píldora. La identidad y «¿Cómo nos
conociste?» no se preguntan antes de leer: `preguntasDeEntrada`
(`services/entrada.dart`) las ofrece tras el primer reto contestado (la llama el
fin de la píldora). La identidad se ofrece hasta tres veces por usuario y móvil,
con «Ahora no»; sin red no se ofrece. Hasta entonces se ve la identidad de
serie. Excepción del core: con Google o correo, si no hay identidad, el core la
pone antes de `destinoTrasLogin`; el camino corto es el del invitado.

## El shell
`lib/screens/home_shell.dart`: cinco pestañas, en el orden de
`PestanaConocimiento`, con la barra de `barra_navegacion.dart` y los textos de
`textos_conocimiento.dart`. Cada pestaña se monta al visitarla por primera vez
y sigue viva (`IndexedStack`); la que no se ve tiene `TickerMode` apagado.

| Pestaña | Fichero |
|---|---|
| Hoy | `hoy_screen.dart` |
| Explorar | `explorar_screen.dart` |
| Match | `match_screen.dart` |
| Biblioteca | `biblioteca_screen.dart` |
| Perfil | `perfil_conocimiento_screen.dart` |

Son **solo el cuerpo**: sin `Scaffold`, `AppBar`, `SafeArea` ni fondo (los pone
el shell). Reciben `activa` (si es la que se ve).

## Por qué no hay `PageView`
Match es una tarjeta que se arrastra de lado; deslizar entre pestañas chocaría.

## Avisos entre pantallas (`ServiciosConocimiento`)
- `pedirPestana(p)`: desde cualquier pantalla de encima; el shell cierra lo que
  haya y va a `p`.
- `avisarCambio()`: algo del usuario cambió (lectura, respuesta, guardado, cola);
  Hoy y las listas recargan.
- `avisarCuentaGuardada()`: el invitado guardó su cuenta; el shell relee el
  usuario y vuelve a montar las pestañas con el id nuevo.

Atrás: desde otra pestaña, a Hoy; en Hoy, dos pulsaciones en menos de 2 s.
