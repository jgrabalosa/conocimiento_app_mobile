# El Menú y el aviso diario

El quinto destino de la barra no es una pestaña: es el panel del core
(`PanelMenuNorday`), que sale encima de la barra y nunca queda elegido. Casi
todo lo que abre son pantallas del core; aquí solo se enchufan
(`lib/screens/menu_conocimiento.dart`, `abrirMenuConocimiento`).

## Cómo se abre

- `HomeShell` mide la barra real (una `GlobalKey`) y llama a
  `abrirMenuConocimiento(context, usuarioId:, alturaBarra:)`. Antes de abrir,
  **se relee `ApiServiceCore.esInvitado()`**: pudo guardar la cuenta en otra
  pantalla. Sin esa lectura el panel enseñaría «Guarda a Nori» de más.
- Dos toques seguidos en «Menú» abren un solo panel (`_menuAbierto`).
- `selectedIndex` de la barra no cambia: tras cerrar el panel sigue elegida la
  pestaña de antes.

## Qué abre cada entrada (por grupos, en este orden)

1. Solo a un **invitado**: «Guarda a Nori» (`destacada`, `cloudUpload`). Los
   servicios se cogen **antes** del `await` y, si guarda, se llama a
   `avisarCuentaGuardada()`: es lo que pasa las lecturas pendientes a la
   cuenta.
2. Apariencia, Tienda (`escaparate`) y Logros. Tienda y Apariencia llevan
   `alIrANori`: es `servicios.pedirPestana(PestanaConocimiento.nori)`, que
   cierra lo que haya encima del shell y va a la pestaña de Nori.
3. Tus ramas (`RamasScreen`: un interruptor por rama, se guarda al tocar y
   siempre queda una encendida) y Aviso diario (`AvisoScreen`).
4. Perfil (`PerfilScreen` del core, con cerrar sesión y **sin**
   `mostrarAvisosApp`: «Avisos de Norday» es de Habits; el de Conocimiento es
   «Aviso diario») y Cómo funciona (`ComoFuncionaScreen`). Si se guarda la
   cuenta desde Perfil, también se llama a `avisarCuentaGuardada()`.

Ya no hay Perfil propio de la app: sus filas son estas entradas.

## Nori

Es una pestaña (`MascotaScreen` del core con `embebida`, `activa`,
`disenoZona` y `alCambiarHojaAbierta`). Con una hoja del cuarto abierta
(despensa, armario) el shell esconde la barra; la hoja trata «Atrás» ella sola
y el shell no hace nada ese toque. Ver `las-pestanas.md`.

## El aviso

- **Lo manda el servidor**, no el móvil: como mucho uno al día, solo si ese día
  no se ha leído ni contestado y hay retos o una racha. Aquí solo se guarda la
  preferencia (`GET` y `PUT /aviso`, `AvisoDiario`). No se programa nada local.
- **El permiso se pide en el fin del primer reto** (tarjeta «¿Te aviso cuando
  toque?», `la-pildora.md`); si lo conceden y el aviso estaba apagado, se enciende.
  La hora se cambia aquí, en el Menú.
- Vive en `AjusteAviso`, dentro de `AvisoScreen` (`Scaffold`, `FondoIdentidad`,
  `AppBar`, `SafeArea` y una `SuperficieIdentidad`).
- La hora va siempre `HH:mm` de 24 horas y con dos cifras (`09:05`); `9:05`
  da 400. Una hora que no se entiende al leerla vale `20:00`.
- Al cambiar algo se pinta ya, se guarda el objeto entero y se queda lo que
  devuelve el servidor; si falla, vuelve a lo de antes y avisa. Mientras guarda,
  interruptor y hora no se tocan.
- Tiene su propio interruptor; en «Perfil» no hay otro que lo apague.
- Sin Firebase (otra tarea) todavía no llega ningún aviso.

## Los logros

Sus textos (`logros_conocimiento.dart`) van a la vez aquí y en el backend: si
uno cambia, cambia en los dos. Sin ellos la celebración enseñaría el código.
