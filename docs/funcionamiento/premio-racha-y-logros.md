# El premio, la racha y los logros

**Las cifras y las reglas son del backend** (`ParametrosConocimiento` y
`docs/funcionamiento/conocimiento.md`, en `habitos-app`): aquí no se calcula
nada.

## El premio

Paga la primera lectura de cada píldora y cada respuesta a un reto; acertar paga
más y fallar no quita nada. Hay un tope diario de monedas y XP.

- La lectura y la respuesta devuelven un `premio` (modelo `Premio`: monedas, XP
  y logros nuevos). En el fin de la píldora se enseña la suma de las dos
  (`Premio.+`).
- **Lo ganado se pinta con `LineaGanado`, del core**: «+10», la moneda y
  «· +2 XP». Es la única excepción a «monedas» con la palabra entera.
- Un reintento con la misma clave devuelve el mismo premio y no paga otra vez.

## La racha

Llega en `GET /hoy` (`dias`, `hoyCuenta`, `protectores`, `protegidaAyer`). Un día
cuenta si se lee o se contesta. Un protector salva un día sin actividad: ese día
no suma, pero la racha sigue. `protegidaAyer` es para que Nori lo cuente en su
saludo. La app no guarda días ni los suma.

## Los logros

- Los 26 códigos `CONO_…` están en `codigosLogrosConocimiento`
  (`lib/l10n/logros_conocimiento.dart`), que registra sus textos en el core con
  `CatalogosCore.registrarLogrosDeDominio`. Cuándo se da cada uno, en
  `docs/funcionamiento/conocimiento.md` de `habitos-app`.
- **Habla Nori**, en primera persona, y el texto tiene que valer antes de
  conseguirlo («Por conseguir») y al celebrarlo.
- **17 van en seis series con medalla** (memoria, aciertos, racha, días, píldoras
  y rutas). «Tus series» las pinta el core, y necesita uno **posterior al
  `v0.73.0`**: con ese, salen sueltos en «Por conseguir», con la categoría
  «Memoria» sin icono propio.
- **Sus textos van a la vez aquí y en el backend**: si uno cambia, cambia en los
  dos. Un logro nuevo del backend sin texto aquí sale con el nombre que manda él.
- Se celebran con `CelebracionService`, del core, al llegar en un premio, pero juntos
  y al acabar la píldora o los retos, no a mitad (`LogrosPorCelebrar`).
- La pantalla de Logros es la del core y enseña también los comunes.
