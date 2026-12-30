# Tocar el paquete (`norday_flutter_core`)

El core va por tag: el `ref:` del `pubspec.yaml`, y su commit en el
`resolved-ref` del `pubspec.lock`, que se versiona. Cuál es hoy, ahí y en el
`CLAUDE.md`.

## Pasar a un tag nuevo

Un cambio en `norday_flutter_core` no llega solo:

1. Se mergea y se tagea allí.
2. Aquí, el `ref:` del `pubspec.yaml` al tag nuevo.
3. `flutter pub upgrade norday_flutter_core`. Si falla con
   `package_graph.json`, `git checkout -- pubspec.lock`, `flutter clean` y otra
   vez.
4. Comprobar el `pubspec.lock`: el `ref:` nuevo y el `resolved-ref` que da
   `git rev-parse "<tag>^{commit}"` en el core.
5. **Del lock solo cambian las tres líneas del core** (`ref`, `resolved-ref`,
   `version`). Si el `pub get` sube otros paquetes, se dejan como estaban y se
   comprueba con `flutter pub get --enforce-lockfile`. La excepción es una
   dependencia nueva que traiga el core.
6. Leer el `CHANGELOG` del core entre los dos tags: un salto puede dejar algo
   de aquí repetido en el core, y entonces se quita de aquí.

**Siete paquetes de esta app llegan también por el core** (`http`,
`shared_preferences`, `google_fonts`, `lucide_icons_flutter`, `audioplayers`,
`lottie` y `path_provider`): su restricción en el `pubspec.yaml` se mantiene
compatible con la del core.

## Probar un core sin tag

- **En local**: `pubspec_overrides.yaml` con la ruta al clon del core
  (`path: C:/Dev/Norday/norday_flutter_core`: no está al lado de este repo). No
  se commitea (está en `.gitignore`).
- **Para una APK de prueba**: el core por commit en la rama de prueba (hoy, `wip-prueba-toque`: la rama de
  trabajo más un commit con solo el `pubspec.yaml` y el `pubspec.lock`), que nunca se
  mergea. Para ponerla al día: unirle la rama de trabajo y, si el core ha cambiado, su
  commit en `ref` y `resolved-ref`. A `main` solo llega el core por tag.
