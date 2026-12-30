# Los dibujos hechos con código

Unas píldoras no traen su dibujo en un Lottie: está hecho en Flutter y lo lleva la app
(`docs/funcionamiento/la-pildora.md`, «Los dibujos hechos con código»). **Este repositorio
es público y ese código no**, así que está partido:

- **`paquetes/dibujos_vacio`**, aquí: el hueco. Un paquete `norday_conocimiento_dibujos` con
  el contrato (`DibujoPropio`) y la lista vacía. Con él la app compila y pasan los tests sin
  permiso para nada más: es lo que usan el robot y un clon limpio.
- **`norday_conocimiento_dibujos`**, repositorio privado: el mismo paquete, con los dibujos.

## Compilar con los de verdad

Una vez, el clon, al lado de este:

```powershell
cd C:\Dev\Conocimiento
git clone https://github.com/jgrabalosa/norday_conocimiento_dibujos.git
```

Y en la raíz de este repositorio, un `pubspec_overrides.yaml` (no se sube: está en
`.gitignore`; si ya lo hay por el core, se le añade):

```yaml
dependency_overrides:
  norday_conocimiento_dibujos:
    path: ../norday_conocimiento_dibujos
```

Luego, `flutter pub get` y lo de siempre. Ese `pub get` cambia el `pubspec.lock`: **no se
sube**; `git checkout -- pubspec.lock` lo deja como estaba.

## Antes de sacar una versión

- **Mirar que lleva los dibujos:** abrir El genio de la moneda y tocar «Repetir con otras
  mil». Sin ellos no falla nada: la tarjeta sale entera, con su dibujo quieto.
- El clon de los dibujos, al día y en la rama que toque: hoy, `wip-dibujos-repaso`; cuando
  Quim la dé por buena, `main`.

## Si cambia el contrato

`lib/src/dibujo_propio.dart` es el mismo fichero en los dos paquetes: se cambia en los dos a
la vez.
