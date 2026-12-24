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
`protegidaAyer`). Se ve en el fin de la píldora («3 días seguidos», desde dos) y en
su serie de Logros, y con ella se ofrece guardar la cuenta a los 3 y a los 7 días
(`cuenta-invitado-conocimiento.md`). `hoyCuenta`, `protectores` y `protegidaAyer`
llegan, pero ninguna pantalla los usa todavía. Un día cuenta si se lee. Un protector
salva un día sin actividad: ese día no suma, pero la racha sigue. La app no guarda
días ni los suma.

## Las medallas de cada tema

Cuatro: al leer un cuarto, la mitad, tres cuartos y todo. **Las da y las guarda el
servidor** y no se quitan aunque el tema crezca. **Cada una es un logro**: el
servidor crea los cuatro de cada tema a partir del contenido («Farolas · Bronce») y
manda su código en la medalla (`logro` en la Biblioteca, `logrosMedallas` en la
lectura). La app no los conoce de antemano: enseña el nombre que manda él.

- **Se celebran una vez, como cualquier logro**: llegan también en
  `premio.logros` y salen en la celebración del core. La fila del fin de la píldora
  no celebra: es para verla y tocarla.
- **Al tocar una se abre Logros en ella** (`irALogro`, `LogrosScreen.irA`): desde el
  fin, desde las cuatro de la Biblioteca y desde «Ver mis logros» de la celebración
  (`CelebracionService.alVerLogro`, que pone `HomeShell`). Una por ganar lleva a su
  serie. Sin código, no se toca.
- En Logros, cada tema es una de «Tus series», con el nombre que manda el servidor.

## Los logros

- Los 26 códigos fijos `CONO_…` (los `CONO_SUBTEMA_…` de las medallas van aparte)
  están en `codigosLogrosConocimiento`
  (`lib/l10n/logros_conocimiento.dart`), que registra sus textos en el core con
  `CatalogosCore.registrarLogrosDeDominio`. Cuándo se da cada uno, en
  `docs/funcionamiento/conocimiento.md` de `habitos-app`.
- **Habla Nori**, en primera persona, y el texto tiene que valer antes de
  conseguirlo («Por conseguir») y al celebrarlo.
- **17 van en seis series con medalla** (memoria, aciertos, racha, días, píldoras
  y colecciones). «Tus series» las pinta el core, que trae sus nombres y la
  categoría «Memoria».
- **Sus textos van a la vez aquí y en el backend**: si uno cambia, cambia en los
  dos. Un logro nuevo del backend sin texto aquí sale con el nombre que manda él.
- Se celebran con `CelebracionService`, del core, al llegar en un premio, pero juntos
  y al acabar la píldora o los retos, no a mitad (`LogrosPorCelebrar`).
- **Con los retos apagados el servidor no manda los diez que los piden**, así que no
  salen en la lista. Sus textos se quedan aquí.
- La pantalla de Logros es la del core y enseña también los comunes.
