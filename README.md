# conocimiento_app_mobile — Norday Conocimiento

App Android de **Norday Conocimiento**, las píldoras de divulgación del
ecosistema **Norday** (`com.norday.conocimiento`). En construcción y nunca
publicada: estado y pendientes en `docs/ESTADO.md`; lo que trae, en
`CHANGELOG.md`.

## Qué hace

- **Píldoras de unos minutos**, en tarjetas que pasan de lado: una portada con
  Nori, «¿Tú qué crees?» (sin respuesta buena), dibujos y animaciones, la idea
  en una frase y sus fuentes. Algunas se pueden escuchar.
- **Retos**: uno al terminar y otros que vuelven días después, cada vez más
  tarde si se aciertan. Con demasiados retos atrasados, Nori pide contestar
  unos pocos antes de abrir una píldora nueva.
- **Rutas por niveles**: al avanzar en un nivel se abre el siguiente.
- **La barra**: Hoy, Nori (su cuarto), Explorar, Biblioteca y Menú (tienda,
  logros, ramas, aviso, perfil). Match (decidir de un gesto si una píldora va a
  «Para leer») se abre desde Explorar.
- **Racha con protectores** y un aviso diario como mucho.
- **Nori** gana con cada lectura y cada reto: monedas y XP, con un tope diario,
  y 26 logros propios. Su cuarto, la tienda y la ropa son los de Norday Habits
  y Norday Focus.
- **Sin cuenta** se usa entera; «Guarda a Nori» la pasa a una cuenta. Funciona
  sola. Hace falta conexión para abrir una píldora; si se corta mientras se
  lee, la lectura se envía al volver la red.
- Tres identidades (Profundidad, Neotokyo+ y Dulce). Solo en español.

Flutter 3.44.4 (Dart 3.12), Android, `flutter_svg`, `lottie`, `audioplayers` y
Lucide Icons. Backend:
[`habitos-app`](https://github.com/jgrabalosa/habitos-app) (módulo
`conocimiento`, `/api/conocimiento`); lo genérico, en
[`norday_flutter_core`](https://github.com/jgrabalosa/norday_flutter_core),
por tag. Las píldoras viven en otro repositorio y se cargan en el backend.

## Compilar

Fuera de Git, y solo para la release: `android/key.properties` con el keystore
de la clave de subida. Todavía no lleva Firebase.

Dos variantes, y siempre se indica una con `--flavor`: `produccion`
(`com.norday.conocimiento`, contra producción) y `prueba`
(`com.norday.conocimiento.prueba`, «Conocimiento PRUEBA», contra staging). El
detalle, en `docs/procedimientos/variantes-y-entornos.md`.

```powershell
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run --flavor prueba --dart-define=NORDAY_API_URL=https://staging-api.norday.app/api
```

Instalada y sin cable, **sin clave de subida** (va firmada con la de
depuración):

```powershell
flutter build apk --profile --flavor prueba --dart-define=NORDAY_API_URL=https://staging-api.norday.app/api
adb install -r build\app\outputs\flutter-apk\app-prueba-profile.apk
```

En release (lo que solo falla con R8 se ve aquí; hace falta
`android/key.properties`):

```powershell
flutter build apk --release --flavor prueba --dart-define=NORDAY_API_URL=https://staging-api.norday.app/api
adb install -r build\app\outputs\flutter-apk\app-prueba-release.apk
```

## Comprobar

```powershell
dart format lib test
flutter analyze
flutter test
```

## Documentación

- [`CLAUDE.md`](CLAUDE.md) — reglas obligatorias y qué leer antes de tocar qué.
- [`docs/`](docs/) — `ESTADO.md` (estado, decisiones y pendientes),
  `funcionamiento/`, `procedimientos/` y `lecciones.md`.
- [`CHANGELOG.md`](CHANGELOG.md) — lo que trae cada versión.

Copyright (c) 2026 Joaquim Grabalosa (Norday). Todos los derechos reservados.
