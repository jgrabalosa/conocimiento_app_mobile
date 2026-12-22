# La píldora

`PildoraScreen` (`lib/screens/pildora_screen.dart`) es una ruta por encima del
shell, abierta con `abrirPildora(context, id)` desde cualquier pestaña. Aquí
deslizar de lado sí vale.

## Fases

`cargando` → `error` (con «Reintentar», o aviso de nivel cerrado / bandeja
llena si el servidor contesta 409) → `leyendo` → `enviando` → `fin` o
`falloEnvio` («Probar otra vez»). El servidor decide si se abre; la app no lo
calcula. Salir a medias no pregunta ni envía nada.

## Páginas

1. **Portada** (`PortadaPildora`): color de la rama, dibujo de la apertura si
   lo hay, rama y minutos, el gancho en grande, el título, los autores; debajo,
   Nori con la frase de la apertura. Sin apertura, sin dibujo ni Nori.
2. **Contenido** (`PaginaContenido`): antetítulo, titular, dibujo y texto. Sin
   dibujo, el titular va grande y en el color de la rama.
3. **Final** (`PaginaFinal`): «Quédate con esto» sobre la rama y «Pruébalo hoy».
4. **Cierre**: Nori, si hay tarjeta `NORI_CIERRE`.

Todo lo opcional puede faltar. Un tipo que la app no conoce (`desconocida`) se
salta; el servidor puede ir por delante.

## Texto

`TextoTarjeta.leer`: una línea `### Antetítulo` y otra `## Titular` arriba; el
resto es Markdown. `TextoFinal.leer` aparta el párrafo `**Cómo aplicarlo hoy:**`.

## Color

`colorDeRama` da el de la rama legible (4,5:1) sobre fondo y tarjetas de la
identidad; `sobreRama` es la letra encima. En el dibujo `currentColor` es el
texto, `#D9663F` el acento de la rama y `#27C76F` el acierto (`ColoresDibujo`).

## Lectura

Cada vez que se llega al final se envía una. Se crea una vez (`clave` y hora) y
los reintentos mandan la misma petición; un doble toque no envía dos. La cola
sin conexión llega en T-331.
