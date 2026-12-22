# El Perfil y el aviso diario

La quinta pestaña es la puerta a lo que no es leer. Casi todo son pantallas del
core; aquí solo se enchufan (`perfil_conocimiento_screen.dart`).

## Qué abre cada fila

- **Tu Nori** (arriba, tocable): el cuarto, con `abrirCuartoNori`
  (`cuarto_nori_screen.dart`), la única forma de abrirlo en la app. También
  desde Hoy, tocando a Nori.
- **NORI**: Tienda (`escaparate`), Apariencia y Logros. Tienda y Apariencia
  llevan `alIrANori`: cierran lo que haya encima del shell y abren el cuarto.
- **TU LECTURA**: Tus ramas (`RamasScreen`: un interruptor
  por rama, se guarda al tocar y siempre queda una encendida) y el aviso diario.
- **TU CUENTA**: Mi cuenta (`PerfilScreen`, con cerrar sesión y **sin**
  `mostrarAvisosApp`: «Avisos de Norday» es de Habits; el de Conocimiento
  está en «Avisos») y Cómo funciona (`ComoFuncionaScreen`).
- Solo a un **invitado**: «Guarda a Nori». Se mira al montar, al pasar a
  activa, al subir `cuentaGuardada` y al volver de Mi cuenta. Si guarda (aquí o
  en Mi cuenta) se llama a `avisarCuentaGuardada()` sin mirar `mounted`: es lo
  que pasa las lecturas pendientes a la cuenta.

## El aviso

- **Lo manda el servidor**, no el móvil: como mucho uno al día, solo si ese día
  no se ha leído ni contestado y hay retos o una racha. Aquí solo se guarda la
  preferencia (`GET` y `PUT /aviso`, `AvisoDiario`). No se programa nada local
  ni se pide permiso de avisos.
- La hora va siempre `HH:mm` de 24 horas y con dos cifras (`09:05`); `9:05`
  da 400. Una hora que no se entiende al leerla vale `20:00`.
- Al cambiar algo se pinta ya, se guarda el objeto entero y se queda lo que
  devuelve el servidor; si falla, vuelve a lo de antes y avisa. Mientras guarda,
  interruptor y hora no se tocan.
- Tiene su propio interruptor en «Avisos»; en «Mi cuenta» no hay otro que lo
  apague.
- Sin Firebase (otra tarea) todavía no llega ningún aviso.

## Los logros

Sus textos (`logros_conocimiento.dart`) van a la vez aquí y en el backend: si
uno cambia, cambia en los dos. Sin ellos la celebración enseñaría el código.
