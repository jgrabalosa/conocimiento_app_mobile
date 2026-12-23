# El premio, la racha y los logros

**Las cifras y las reglas son del backend** (`ParametrosConocimiento` y
`docs/funcionamiento/conocimiento.md`, en `habitos-app`): aquí no se calcula
nada.

## El premio

Paga la primera lectura de cada píldora (y, con los retos encendidos, cada
respuesta: acertar paga más y fallar no quita nada). Hay un tope diario de monedas y XP.

- La lectura y la respuesta devuelven un `premio` (modelo `Premio`: monedas, XP
  y logros nuevos). En el fin de la píldora se enseña la suma de las dos
  (`Premio.+`).
- **Lo ganado se pinta con `LineaGanado`, del core**: «+10», la moneda y
  «· +2 XP». Es la única excepción a «monedas» con la palabra entera.
- Un reintento con la misma clave devuelve el mismo premio y no paga otra vez.

## La racha

Llega en la respuesta de cada lectura (`dias`, `hoyCuenta`, `protectores`,
`protegidaAyer`). Hoy solo se usa para ofrecer guardar la cuenta a los 3 y a los 7
días; se ve en Logros. Un día cuenta si se lee. Un protector salva un día sin actividad: ese día
no suma, pero la racha sigue. La app no guarda días ni los suma.

## Las medallas de cada tema

Cuatro: al leer un cuarto, la mitad, tres cuartos y todo. **Las da y las guarda el
servidor** y no se quitan aunque el tema crezca. No dan monedas. Se ven en la
Biblioteca y, al ganarlas, en el fin de la píldora. Los dibujos son los de las
medallas de los logros (`medallaDeCuarto`), pero **no son logros**.

## Los logros

- Los 26 códigos `CONO_…` están en `codigosLogrosConocimiento`
  (`lib/l10n/logros_conocimiento.dart`), que registra sus textos en el core con
  `CatalogosCore.registrarLogrosDeDominio`. Cuándo se da cada uno, en
  `docs/funcionamiento/conocimiento.md` de `habitos-app`.
- **Habla Nori**, en primera persona, y el texto tiene que valer antes de
  conseguirlo («Por conseguir») y al celebrarlo.
- **17 van en seis series con medalla** (memoria, aciertos, racha, días, píldoras
  y rutas). «Tus series» las pinta el core desde el `v0.74.0`, que trae
  sus nombres y la categoría «Memoria».
- **Sus textos van a la vez aquí y en el backend**: si uno cambia, cambia en los
  dos. Un logro nuevo del backend sin texto aquí sale con el nombre que manda él.
- Se celebran con `CelebracionService`, del core, al llegar en un premio, pero juntos
  y al acabar la píldora o los retos, no a mitad (`LogrosPorCelebrar`).
- **Con los retos apagados el servidor no manda los diez que los piden**, así que no
  salen en la lista. Sus textos se quedan aquí.
- La pantalla de Logros es la del core y enseña también los comunes.
