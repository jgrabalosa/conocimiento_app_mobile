# conocimiento_app_mobile — Norday Conocimiento

App Android de **Norday Conocimiento**, las píldoras de divulgación del
ecosistema **Norday** (`com.norday.conocimiento`). En construcción, sin
publicar.

Flutter 3.44.4 (Dart 3.12) y Lucide Icons. Backend:
[`habitos-app`](https://github.com/jgrabalosa/habitos-app) (módulo
`conocimiento`, `/api/conocimiento`); lo genérico, en
[`norday_flutter_core`](https://github.com/jgrabalosa/norday_flutter_core),
por tag.

## Compilar

Dos variantes, y siempre se indica una con `--flavor`: `produccion`
(`com.norday.conocimiento`, contra producción) y `prueba`
(`com.norday.conocimiento.prueba`, «Conocimiento PRUEBA», contra staging).

```powershell
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run --flavor prueba --dart-define=NORDAY_API_URL=https://staging-api.norday.app/api
```

Una APK para probar en el móvil **sin clave de subida** (firmada con la de
depuración, casi tan suelta como la release):

```powershell
flutter build apk --profile --flavor prueba --dart-define=NORDAY_API_URL=https://staging-api.norday.app/api
```

Aún no lleva Firebase: sin «Continuar con Google», sin avisos y sin medición;
lo demás funciona, y se entra como invitado o con correo.

En release (hace falta `android/key.properties`, fuera de Git):

```powershell
flutter build apk --release --flavor prueba --dart-define=NORDAY_API_URL=https://staging-api.norday.app/api
```

## Comprobar

```powershell
dart format lib test
flutter analyze
flutter test
```

Las reglas de trabajo, en `CLAUDE.md`. Copyright (c) 2026 Joaquim Grabalosa
(Norday). Todos los derechos reservados.
