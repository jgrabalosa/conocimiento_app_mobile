import 'package:flutter/foundation.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

/// Disparadores: lo que se mide de Conocimiento y el servidor no puede saber
/// (las lecturas y las respuestas ya las tiene él). Sin datos personales: ni
/// lo que se piensa en «¿Tú qué crees?», que no sale del móvil. Entrar, darse
/// de alta y «Guarda a Nori» los mide el core ([AnalyticsCore]).
///
/// Como [AnalyticsCore], ningún método lanza: medir nunca puede romper lo que
/// se mide. Hasta que la app lleve Firebase, los eventos se pierden sin más.
/// Se llaman sin esperar (`unawaited`).
class AnalyticsConocimiento {
  const AnalyticsConocimiento._();

  /// Por dónde salen los eventos. Los tests lo cambian: sin Firebase,
  /// `logEvent` falla y no se vería qué se registra.
  @visibleForTesting
  static Future<void> Function(String nombre, Map<String, Object> parametros)
  enviarEvento = _enviarAFirebase;

  static Future<void> _enviarAFirebase(
    String nombre,
    Map<String, Object> parametros,
  ) => AnalyticsCore.analytics.logEvent(name: nombre, parameters: parametros);

  /// Vuelve a mandar a Firebase (para el `tearDown` de los tests).
  @visibleForTesting
  static void restaurar() => enviarEvento = _enviarAFirebase;

  static Future<void> _medir(
    String nombre, [
    Map<String, Object> parametros = const {},
  ]) async {
    try {
      await enviarEvento(nombre, parametros);
    } catch (e) {
      debugPrint('Analytics: no se registró $nombre: $e');
    }
  }

  /// Se cambiaron «Tus temas»; [encendidos], los subtemas que quedan.
  static Future<void> temasCambiados(int encendidos) =>
      _medir('temas_cambiados', {'encendidos': encendidos});

  /// La primera píldora de quien llega nuevo: si la ha elegido él o ha dejado
  /// que elija Nori.
  static Future<void> entradaPildora(int pildoraId, {required bool nori}) =>
      _medir('entrada_pildora', {
        'pildora': pildoraId,
        'elige': nori ? 'nori' : 'usuario',
      });

  /// Pasó de la portada.
  static Future<void> pildoraEmpezada(int pildoraId) =>
      _medir('pildora_empezada', {'pildora': pildoraId});

  /// Se cerró a medio leer. [pagina] cuenta desde 1; la portada es la 1.
  static Future<void> pildoraAbandonada(
    int pildoraId, {
    required int pagina,
    required int total,
  }) => _medir('pildora_abandonada', {
    'pildora': pildoraId,
    'pagina': pagina,
    'total': total,
  });

  /// Al terminar una píldora con «¿Tú qué crees?»: si se contestó. Qué se
  /// contestó, no.
  static Future<void> preguntaPrevia(
    int pildoraId, {
    required bool contestada,
  }) => _medir('pregunta_previa', {
    'pildora': pildoraId,
    'contestada': contestada ? 'si' : 'no',
  });

  /// «Dejarlo para luego» en el reto de una píldora.
  static Future<void> retoDejado(int pildoraId) =>
      _medir('reto_dejado', {'pildora': pildoraId});

  /// Qué contestó a «¿Te aviso cuando toque?»: `si`, `denegado` (dijo que sí
  /// y el sistema no dio el permiso) o `no`.
  static Future<void> avisosPregunta(String respuesta) =>
      _medir('avisos_pregunta', {'respuesta': respuesta});

  /// Salió el freno al ir a abrir una píldora.
  static Future<void> frenoVisto(int faltan) =>
      _medir('freno_visto', {'faltan': faltan});

  /// Qué se hizo ante el freno: `responder` o `volver`.
  static Future<void> frenoDecision(String decision) =>
      _medir('freno_decision', {'decision': decision});

  /// Una decisión en Match: `leer`, `luego`, `no` o `deshacer`.
  static Future<void> match(String decision) =>
      _medir('match_decision', {'decision': decision});

  /// «¿Te acuerdas de esta idea?»: `si`, `releer` o `ahora_no`.
  static Future<void> recuerdo(String respuesta) =>
      _medir('recuerdo_idea', {'respuesta': respuesta});

  static Future<void> compartida(int pildoraId) =>
      _medir('pildora_compartida', {'pildora': pildoraId});

  /// Se cerró «Aa» con algo cambiado: el paso (0 a 4) y el papel.
  static Future<void> lecturaAjuste(int paso, String papel) =>
      _medir('lectura_ajuste', {'paso': paso, 'papel': papel});

  static Future<void> escuchada(int pildoraId) =>
      _medir('pildora_escuchada', {'pildora': pildoraId});
}
