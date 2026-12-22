# Norday Conocimiento — app móvil (Flutter)

Píldoras de divulgación de 2-4 minutos en tarjetas, con retos que vuelven días
después (repaso espaciado). Tercera app del ecosistema Norday; el dominio se
llama **conocimiento** en el código y en el backend. Lo genérico vive en
[norday_flutter_core](https://github.com/jgrabalosa/norday_flutter_core), que
se consume por tag. **Nunca publicada y en construcción.** Este repo es
**público**: aquí no van ni el diseño de producto ni las píldoras.

## Motor vs Disparadores

- **Motor** (genérico: cuenta, monedas, tienda, Nori, logros, identidades) →
  `norday_flutter_core`; **Disparadores** (lo que sabe de píldoras, retos y
  rutas) → aquí. El paquete no importa de aquí; la app fija
  `ApiServiceCore.appId = 'conocimiento'` antes de `runApp`.
- **No conoce ni hábitos ni sesiones de Focus**, y funciona sin las otras apps.
- **El servidor manda**: el freno, los candados, qué reto vence y si una
  respuesta acierta los decide el backend. La app no los calcula.
- Antes de tocar `screens/`, lee `docs/funcionamiento/estructura-de-la-app.md`.
- Antes de tocar una pestaña (`hoy_screen.dart`, cómo recarga), lee
  `docs/funcionamiento/las-pestanas.md`.
- Antes de tocar `pildora_screen.dart` o sus piezas (`paginas_pildora`,
  `visual_pildora`, `color_rama`…), lee `docs/funcionamiento/la-pildora.md`.
- Antes de tocar `cola_lecturas.dart` o cómo se envía una lectura, lee
  `docs/funcionamiento/cola-de-lecturas.md`.
- Antes de tocar `barra_escuchar.dart`, `reproductor_audio.dart` o el botón
  «Escuchar» de la píldora, lee `docs/funcionamiento/escuchar.md`.
- Antes de tocar `bandeja_screen.dart`, `vista_freno.dart` o el 409
  `BANDEJA_LLENA`, lee `docs/funcionamiento/bandeja-y-freno.md`.
- Antes de tocar `perfil_conocimiento_screen.dart`, `ajuste_aviso.dart` o los
  textos de los logros, lee `docs/funcionamiento/perfil-y-aviso.md`.
- Las pantallas cogen todo de `AmbitoConocimiento.de(context)`
  (`ServiciosConocimiento`); en los tests, `Montaje` y `ApiFalsa`
  (`test/montaje.dart`).

## Marca (en toda UI nueva)

- **Norday Conocimiento**. Tres identidades: Profundidad, Neotokyo+ y Dulce.
- **La cara de Norday es Nori**, y Nori es chico.
- `SuperficieIdentidad` (nunca un `Card` ni un `Container` con borde a mano) y
  `FondoIdentidad`. Paleta por `tokens(context)`, iconos Lucide, `AppSpacing`
  (rejilla de 4) y letra por roles de `textTheme`, nunca `fontSize`. Un
  `ListTile` no va dentro de un `DecoratedBox` con color.

## Textos

Ninguna pantalla lleva literales: todo en `lib/l10n/app_es.arb`
(`AppLocalizations`). Solo español en la v1. Tras tocar un ARB,
`flutter gen-l10n`; los `app_localizations*.dart` no se versionan. «Monedas»,
la palabra entera, salvo lo ganado (`LineaGanado`, del core).

## Compilar

- **`--flavor` siempre** (`produccion` o `prueba`, esta contra staging).
  `lib/entorno.dart` para la app si el flavor y la URL no cuadran: no se quita.
- **El core va por tag** (hoy `v0.73.0`); `pubspec.lock` se versiona y de él
  solo cambian las líneas del core; `pubspec_overrides.yaml` no se commitea.
  Sin mover el lock: `flutter pub get --enforce-lockfile`.
- Una dependencia nueva, solo si la tarea la nombra.
- El servidor del robot no compila Android: `analyze` y `test`.
- **R8 (release) borra lo que se crea por reflexión**: lo nativo se prueba en
  la APK release.

## Formato, Git y trabajo con Quim

- Antes de cada commit con `.dart`: `dart format lib test` (nunca
  `dart format .`) y después `flutter analyze`. Un cambio que solo reformatea,
  en su propio commit.
- Un paso a la vez; si algo admite varios diseños, preguntar antes.
- Todo entra a `main` por PR y solo con el sí de Quim.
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
