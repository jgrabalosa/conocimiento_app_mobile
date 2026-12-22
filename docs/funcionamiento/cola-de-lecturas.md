# La cola de lecturas

`lib/services/cola_lecturas.dart`. Una entrada por píldora terminada, guardada
en el móvil (`SharedPreferences`, clave `conocimiento_cola_lecturas`) **antes**
de enviarla: matar la app a mitad no pierde nada. Es la cola de sesiones de
Focus, recortada a lecturas.

## Cuándo se envía

En el momento de terminar; si no, al terminar otra, al abrir la app, al volver a
ella (`AppLifecycleListener` en `HomeShell`) y con un temporizador: 30 s, 1 min,
2 min… hasta 30 min. Sin red solo se intenta la primera de la fila.

## Qué es definitivo

- **200/201**: enviada, sale. **400, 404 y 409**: sale y no se reintenta.
- **5xx, 429, sin red**: se queda. Siempre la misma clave y el mismo cuerpo
  (con su `leidaUtc`): el servidor contesta lo mismo y no paga dos veces.

## Los 7 días

Una lectura de más de 7 días se olvida sin enviarla: el servidor no la admite.

## Los dueños

Cada entrada lleva su `usuarioId` y solo se envía con esa sesión abierta (se
comprueba antes de cada envío). Si un invitado guarda su cuenta y se junta con
una que ya existía, `HomeShell` llama a `cambiarDueno` y pasan a ella.

## Si el móvil no guarda

`encolar` da `false` (no se pudo leer o escribir la cola, y nada se escribe sin
haberla leído): la pantalla envía directo y, si falla, «Probar otra vez».

## Por qué el reto no tiene cola

Contestar lo decide el servidor (acierto, premio, si vence). Sin red no se
puede, así que el reto se queda pegado a la píldora. Solo lecturas en la cola.
