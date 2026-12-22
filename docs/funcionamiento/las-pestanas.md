# Las pestañas

El shell monta cada pestaña la primera vez que se visita y luego sigue viva;
`activa` dice cuál se ve. Todas recargan igual.

## Cómo recarga una pestaña

- **La primera vez**, al montarse: con rueda; si falla y no hay nada, `ErrorCarga`.
- **Después, sin rueda**, cuando sube `servicios.cambios` con la pestaña a la
  vista, y siempre que `activa` pasa de `false` a `true` (`didUpdateWidget`).
  Con `activa: false` no pide nada.
- Mientras llega lo nuevo se ve lo de antes; si falla, se queda lo de antes.
- **El contador:** `final vuelta = ++_vuelta;` antes de pedir y, tras el
  `await`, `if (!mounted || vuelta != _vuelta) return;`. Gana la última pedida.
- `ServiciosConocimiento` se coge una vez en `didChangeDependencies`; el oyente
  de `cambios` se quita en `dispose`.

## Hoy

Una sola llamada, `GET /hoy`. Además recarga al volver a primer plano y al tirar
hacia abajo (esta última avisa si falla). De arriba abajo:

1. Nori con su saludo (el primero que se cumpla: protegida ayer, freno, reto,
   retos, nada, hechas hoy, saludo). Tocarlo pide la pestaña de Nori
   (`pedirPestana(PestanaConocimiento.nori)`).
2. La píldora (su portada en `CartelPildora`) o «Nada nuevo».
3. La bandeja. **Con el freno (`faltan > 0`) sube encima de la píldora.**
4. La racha y sus protectores.
5. La ruta en curso, si hay; al tocarla abre `RutaScreen` (`abrirRuta`).

El freno y los protectores los cuenta el servidor; la app no compara
`pendientes` con `limite`.

## Nori

Es una pestaña: `MascotaScreen` del core con `embebida`, `activa`, `disenoZona`,
`alCambiarHojaAbierta` y las dos `AyudaCampo`. Su texto en la barra es el nombre
que le puso el usuario (`nombreMascotaNotifier`; vacío o en blanco, «Nori»).
Detrás de la barra de estado se pinta `PaletaCuarto.techo` (crema) y los iconos
van oscuros (`FranjaBarraEstado`).

- **Con una hoja abierta** (despensa, armario) la barra se esconde
  (`_barraEscondible`; `extendBody`, `resizeToAvoidBottomInset: false` y
  `SafeArea(bottom: false)`) para que la hoja llegue hasta abajo. «Atrás» la
  cierra la propia hoja (su `PopScope`); el shell no hace nada ese toque
  (`_hojaCerradaAhora`). Al irse de la pestaña, la hoja se cierra sola y la
  barra vuelve.
- Ir con Nori desde cualquier sitio: `pedirPestana(PestanaConocimiento.nori)`
  (Hoy, y `alIrANori` de Tienda y Apariencia). Sin red, el cuarto enseña su
  propio error.

## Explorar

Dos llamadas a la vez, `GET /categorias` y `GET /rutas`; las rutas se juntan a
su rama por `ramaId`. De arriba abajo: el título de la pestaña
(`navExplorar`); la tarjeta «¿No sabes qué leer?» (`SuperficieIdentidad` con tres
portadas en abanico —decorativas, con el color de las tres primeras ramas y el
icono de la primera delante; se esconden con letra > 1,5 o a menos de 300 de
ancho útil— y el botón `explorar_match`, que abre Match, también sin rutas); y
«Rutas» (`explorarRutas`), una tarjeta por ruta. Las rutas van por el `orden` de
su rama y, dentro, como vienen. No hay cabeceras por rama: cada `CartelRuta`
lleva arriba el nombre de la suya. Una ruta cuya rama no está en el catálogo no
sale. Sin ninguna ruta, el título, la tarjeta de Match y el texto del vacío.

`CartelRuta`: el color de su rama, el nombre de la rama, el título, la
descripción y el avance. **Sin empezar** (`hechas == 0`), en vez de barra y
«0 de n», `rutaSinEmpezar(n)`. Lleva `portadaSvg` (el dibujo de su primera píldora,
lo elige el servidor) y, si no lo hay, el icono de su rama sobre el disco
(`DibujoPortada`, ver `la-pildora.md`). Con letra > 1,5 o a menos de 260 de ancho el
dibujo cede el sitio al texto. Recarga como todas las pestañas. Tocar una ruta
abre `RutaScreen`.

## La ruta

`RutaScreen` pide `GET /rutas/{id}` al abrir y cada vez que sube `cambios`
(misma recarga sin rueda y mismo contador), así que al volver de una píldora se
pone al día sola. Arriba, su `CartelRuta`
sin título (está en la barra). Debajo, una lista por niveles con su camino al lado: cada píldora
es un paso (`PasoRuta`: punto, relleno si está hecha, y el trozo de línea que
la une con las vecinas; la cabecera de cada nivel corta el camino).

**El candado lo pone el servidor.** `abierto`, `faltan` y el `estado` de cada
píldora vienen dados; la app no cuenta ni decide nada, solo lo pinta. Una
píldora ya leída sigue abierta aunque su nivel esté cerrado (`HECHA`, no
`BLOQUEADA`). Tocar una `bloqueada` avisa con el texto del candado de su nivel
y no abre nada; con lo demás, `abrirPildora`. Un 404 es que la ruta se ha
retirado: `EstadoVacio` con «Volver».

## Match

Pantalla propia (`abrirMatch`, `Scaffold` con título «Elegir al vuelo»), no
pestaña: de momento se abre desde Explorar. Tapada por otra pantalla (Para
leer) sigue oyendo `cambios` y solo refresca la cuenta (y la tarjeta, si no hay
ninguna). Una tarjeta con la portada de una píldora (`CartelPildora` a pantalla llena:
el color de su rama, el dibujo —o el icono de su rama— y el gancho en grande) y
dos caminos: a la derecha, «Para leer»; a la izquierda, «Paso» (botón sin rojo).
**No abre la píldora ni gasta nada: decidir es gratis.** El botón «Para leer · n»
(`match_para_leer`; `n`, lo que devuelve `GET /cola`) abre `ParaLeerScreen`: va
como acción de la `AppBar` con ancho ≥ 400 y letra ≤ 1,3; si no, debajo de la
barra. Bajo los botones, `matchDeslizar` («También puedes deslizar la tarjeta.»),
que se esconde con menos de 560 de alto o letra > 1,5.

- **El servidor sortea** la siguiente (`GET /pildoras/siguiente`, solo de
  niveles abiertos): pedir dos veces puede dar dos distintas. Por eso **no se
  vuelve a pedir la tarjeta que se está viendo**: al volver a la pestaña o subir
  `cambios` solo se pide si no hay ninguna a la vista (vacío o error). La
  cuenta de «Para leer» sí se pide siempre.
- **Derecha:** `POST …/cola`. Bien: `avisarCambio()` y la siguiente. Mal: vuelve
  **la misma** tarjeta (con otra clave: la anterior ya «decidió») y un aviso.
  Repetir la petición con una que ya está no hace nada en el servidor.
- **Izquierda:** `descartar`; si falla se sigue sin decir nada (lo peor es que
  vuelva a salir). No llama a `avisarCambio()`: nada que se vea en otro sitio
  cambia. Si tampoco llega la siguiente, `ErrorCarga`.
- Una tarjeta decide una sola vez y mientras se manda no hay otra que tocar.
  Con «reducir movimiento» la tarjeta sale sin animación y el aviso llega igual.
- Sin tarjetas, `EstadoVacio`, con un botón a «Para leer» si la cola tiene algo.
- Sin red, no se decide: nada se guarda en el móvil para mandarlo luego.

## Biblioteca

Tres pestañas (`PestanasBotones`, prefijo `biblioteca_`): **Para leer**,
**Leídas** y **Guardadas**, y debajo una fila de ramas (`Todas` y una por rama
de `categorias()`, por `orden`). La pestaña y la rama elegidas se quedan al
cambiar de pestaña del shell; la rama vale para las tres.

- **Con cuál abre**: se decide una sola vez, al montarse, con `cola()`: vacía,
  `Leídas`; con algo o con error, `Para leer` (que ya enseña su error). Si la
  persona toca una pestaña antes de que conteste, manda la persona. Después no
  salta sola, aunque la cola se vacíe.
- **Ramas**: se piden una vez; si fallan, solo «Todas», y se reintentan al
  volver a la pestaña (`activa` de `false` a `true`).
- **Filtro de rama**: lo aplica el servidor (`coleccion?categoriaId=`) en
  Leídas y Guardadas; solo en «Para leer» se filtra en la app, sin pedir otra
  vez (`ListaParaLeer`).
- **`ListaColeccion`** (Leídas y Guardadas, con clave por pestaña y rama):
  rueda solo la primera vez; luego recarga sin rueda cuando sube `cambios` y
  cuando `activa` pasa a `true`; con `activa: false` no pide nada. Un contador
  descarta la respuesta vieja, así que la de la pestaña anterior no pisa la
  nueva. Si recargar falla, se queda lo de antes.
- **Guardar es una marca aparte de leer**: una píldora puede estar leída,
  guardada, las dos o ninguna. Guardar **no la abre ni la marca como leída**; si
  toca el freno, tocará igual (lo decide el servidor). `PUT …/guardar` lleva el
  valor, no «cambia»; el icono no cambia hasta que contesta, y mientras tanto
  ese botón no hace nada. Si falla, aviso y todo como estaba.
- **Con el freno puesto** lo leído se puede releer: el freno manda aquí.

## `ListaParaLeer`

Lo que se mandó a la derecha, la más antigua primero (`GET /cola`, al montarse
y cada vez que sube `cambios`, sin rueda después de la primera). La usan
`ParaLeerScreen` y la Biblioteca; con `ramaId` filtra aquí, sin pedir otra vez.
Tocar una fila abre la píldora. La `x` la quita (`quitarDeCola`) y el
`SnackBar` ofrece «Deshacer» (`ponerEnCola`); este guarda los servicios antes,
así que vale aunque la lista ya no esté montada. Un segundo toque mientras se
quita no hace nada; si falla, aviso y la fila sigue.

## `FilaPildora`

La fila común de una píldora en una lista (la ruta, «Para leer» y la
Biblioteca, después): icono y texto por estado, título a dos líneas, `conRama`
para anteponer la rama y `accion` a la derecha, que se toca sin disparar
`alTocar`. TalkBack lee título y estado como un solo botón.

## Lo que se nota

Cuatro momentos se notan con una vibración corta y un brinco pequeño de lo que
ha cambiado. Nada más: ni sonidos ni confeti. Fallar un reto no vibra ni se
mueve.

| Momento | Vibración | Movimiento |
|---|---|---|
| Acertar un reto | `lightImpact` | la opción buena, hasta 1,04 |
| Decidir en Match (dedo o botón) | `lightImpact` | el que ya tiene la tarjeta |
| Completar un nivel, al verlo en su ruta | `heavyImpact` | la cabecera del nivel, hasta 1,08 |
| Subir la racha, al verlo en Hoy | ninguna | la llama, hasta 1,25 |

Lo hace `Brinco` (`lib/widgets/brinco.dart`): salta cuando cambia su `senal`.
Si en ese momento está tapado por otra pantalla o en una pestaña que no se ve
(`TickerMode` apagado), **espera a verse**: el nivel que se completa dentro de
una píldora salta, con su vibración, al volver a la ruta. Con «reducir
movimiento» no se mueve, pero la vibración llega (Android la calla si el móvil
tiene apagada la de los toques; la app no pregunta ni pide permisos).

Solo salta lo que **sube** respecto a lo que se estaba viendo: al entrar en la
pantalla o con una recarga que trae lo mismo, no. La ruta compara `hechas` y
`total` de cada nivel (los del servidor); Hoy, `racha.dias`.
