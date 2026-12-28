# Norday Conocimiento — app móvil (Flutter)

Píldoras de divulgación de 2-4 minutos en tarjetas: en **Match** se consiguen y en
la **Biblioteca** se llena la colección. Tiene también retos con repaso espaciado,
**apagados por el servidor** hasta que tengan su pantalla. El dominio se llama
**conocimiento** en el código y en el backend. Lo genérico vive en
[norday_flutter_core](https://github.com/jgrabalosa/norday_flutter_core), que
se consume por tag. **Nunca publicada y en construcción.** Este repo es
**público**: aquí no van ni el diseño de producto ni las píldoras. Qué hace:
`README.md`. En qué estado está, qué se ha decidido y qué falta:
`docs/ESTADO.md`.

## Antes de tocar…, lee…

- `main.dart`, `home_shell.dart`, `services/servicios_conocimiento.dart`, la
  entrada, las barras de Android (`barras_sistema.dart`) o lo que se mide
  (`AnalyticsConocimiento`): `docs/funcionamiento/estructura-de-la-app.md`.
- Una pestaña (Match, Biblioteca, Nori), «Tus temas», «¿Te acuerdas de esta idea?»
  (`recuerdo.dart`) o `Brinco`:
  `docs/funcionamiento/las-pestanas.md`.
- `copias_movil.dart` o lo que se ve sin conexión:
  `docs/funcionamiento/sin-conexion.md`.
- `pildora_screen.dart` o sus piezas (la portada, los dibujos, las animaciones,
  «¿Tú qué crees?», «Aa», el reto, el fin, `lib/theme/`):
  `docs/funcionamiento/la-pildora.md`.
- `cola_lecturas.dart` o cómo se envía una lectura:
  `docs/funcionamiento/cola-de-lecturas.md`.
- `bandeja_screen.dart`, `vista_freno.dart` o el 409 `BANDEJA_LLENA`:
  `docs/funcionamiento/bandeja-y-freno.md`.
- El audio (`barra_escuchar.dart`, `reproductor_audio.dart`):
  `docs/funcionamiento/escuchar.md`.
- `menu_conocimiento.dart`, `ajustes_screen.dart` o el aviso diario:
  `docs/funcionamiento/menu-y-aviso.md`.
- El premio (`Premio`, `LineaGanado`), la racha, las medallas o los logros:
  `docs/funcionamiento/premio-racha-y-logros.md`.
- El arranque sin sesión, el invitado, «Guarda a Nori» o cerrar sesión:
  `docs/funcionamiento/cuenta-invitado-conocimiento.md`.
- `app_es.arb`, un texto nuevo o «Cómo funciona»:
  `docs/funcionamiento/textos.md`.
- El `ref:` del core, el `pubspec.lock` o un core sin tag:
  `docs/procedimientos/tocar-el-paquete.md`.
- **Los dibujos hechos con código** van en un repositorio privado; aquí, su hueco:
  `docs/procedimientos/los-dibujos-propios.md`. Nada de ellos se sube a este.
- Flavors, `lib/entorno.dart`, la cinta «PRUEBA», Firebase, Google Sign-In o
  `build.gradle.kts`: `docs/procedimientos/variantes-y-entornos.md`.
- Un test o algo que solo falla en release: `docs/lecciones.md`.

## Motor vs Disparadores

- **Motor** (genérico: cuenta, monedas, tienda, Nori, logros, identidades) →
  `norday_flutter_core`; **Disparadores** (lo que sabe de píldoras, temas y
  retos) → aquí. El paquete no importa de aquí; la app fija
  `ApiServiceCore.appId = 'conocimiento'` antes de `runApp`.
- **No conoce ni hábitos ni sesiones de Focus**, y funciona sin las otras apps.
- **El servidor manda**: qué sale en Match, qué está abierto, las cuentas, las
  medallas y todo lo de los retos lo decide el backend. La app no lo calcula.
- **La Biblioteca y las píldoras se piden por `servicios.copias`**, no por la API:
  es lo que deja leer sin conexión y abrir sin esperar.
- Las pantallas cogen todo de `AmbitoConocimiento.de(context)`
  (`ServiciosConocimiento`); en los tests, `Montaje` y `ApiFalsa`
  (`test/montaje.dart`).

## Marca (en toda UI nueva)

- **Norday Conocimiento**. Tres identidades: Profundidad, Neotokyo+ y Dulce.
- **La cara de Norday es Nori**, y Nori es chico. **Icono**: Nori con un libro
  verde sobre terracota (`#D9663F`), de marketing; las capas, en `store/`. No
  inventar otro.
- `SuperficieIdentidad` (nunca un `Card` ni un `Container` con borde a mano) y
  `FondoIdentidad`; donde se lee, `FondoIdentidad.conTexto()`. Un dato (una cuenta,
  unos minutos), en `estiloDato(context)`. La barra de abajo, la del core
  (`barraNavegacionIdentidad`). Paleta por `tokens(context)`, iconos Lucide, `AppSpacing`
  (rejilla de 4) y letra por roles de `textTheme`, nunca `fontSize`. Un
  `ListTile` no va dentro de un `DecoratedBox` con color.
- **Lo que se lee va en papel** (`HojaPapel`, `tintas(context)`; `lib/theme/papel.dart`)
  **y en `LetraLectura`**, el único sitio con `fontSize` (`letra_lectura.dart`).

## Textos

Ninguna pantalla lleva literales: todo en `lib/l10n/app_es.arb`
(`AppLocalizations`). Solo español en la v1. Tras tocar un ARB,
`flutter gen-l10n`; los `app_localizations*.dart` no se versionan. «Monedas»,
la palabra entera, salvo lo ganado (`LineaGanado`, del core).

## Compilar

- **`--flavor` siempre** (`produccion` o `prueba`, esta contra staging).
  `lib/entorno.dart` para la app si el flavor y la URL no cuadran: no se quita.
- **El core va por tag.** El `pubspec.yaml` dice `v0.75.0`, pero **el código ya pide
  el siguiente, que aún no tiene tag: así no compila.** Se compila desde
  `wip-prueba-comun`, con ese core por commit (`docs/ESTADO.md`, «Las ramas»).
- `pubspec.lock` se versiona y de él solo cambian las líneas del core;
  `pubspec_overrides.yaml` no se commitea. Sin mover el lock:
  `flutter pub get --enforce-lockfile`.
- Una dependencia nueva, solo si la tarea la nombra.
- El servidor del robot no compila Android: `analyze` y `test`.
- **R8 (release) borra lo que se crea por reflexión**: lo nativo se prueba en
  la APK release.

## Formato, Git y trabajo con Quim

- Antes de cada commit con `.dart`: `dart format lib test` (nunca
  `dart format .`) y después `flutter analyze`. Un cambio que solo reformatea,
  en su propio commit.
- Un paso a la vez; si algo admite varios diseños, preguntar antes.
- **Todo entra a `main` por PR** (Claude en `wip-<tema>`) y solo con el sí de
  Quim.
- **`CHANGELOG.md`**: lo que nota el usuario, al final de «Sin publicar». Al
  publicar, Quim la renombra con la versión.
- `git --no-pager` en `diff` y `log`.

## Lecciones que valen en cada sesión

- **Test en rojo antes del arreglo**: si pasa sin arreglar, no demuestra nada.
- **Ningún test depende de la fecha de hoy**: el reloj se inyecta.
- **El fondo de la identidad y Nori se animan sin fin**: nada de
  `pumpAndSettle` donde salen; `pump` con duración.
- En `testWidgets` no hay Firebase, red ni `getUsuarioLocal()`: se inyectan.
- Una pantalla nueva se prueba en las tres identidades, con letra grande (×2)
  y a 320 de ancho, sin desbordes.
- **Las cifras se cuentan contra el repositorio**; un filtro vacío no es un
  resultado.
