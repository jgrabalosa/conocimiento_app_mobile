# Estructura de la app

## Arranque y portal
`main()` fija `ApiServiceCore.appId = 'conocimiento'`, monta `ServiciosConocimiento`
bajo `AmbitoConocimiento` y arranca con `SplashScreen`. Tras login o sesión
restaurada entra `PortalConocimiento`: pide `api.preferencias()` una sola vez
(otra en «Reintentar»). Con una categoría en `QUIERE` va a `HomeShell`; sin
ninguna, al onboarding, que también acaba en `HomeShell`.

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
