import 'package:flutter/widgets.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'app_localizations.dart';

/// Los códigos de logro de esta app, los mismos que manda el backend.
const List<String> codigosLogrosConocimiento = [
  'CONO_PRIMERA_PILDORA',
  'CONO_PRIMER_ACIERTO',
  'CONO_RACHA_3',
  'CONO_RACHA_7',
  'CONO_RACHA_30',
  'CONO_PILDORAS_10',
  'CONO_50_ACIERTOS',
  'CONO_NIVEL_COMPLETO',
  'CONO_TRES_RAMAS',
];

/// Pone los nombres y descripciones de los logros de esta app en el catálogo
/// del core. Los textos van a la vez aquí y en el backend.
void registrarLogrosConocimiento() {
  CatalogosCore.registrarLogrosDeDominio(
    nombres: _nombres,
    descripciones: _descripciones,
  );
}

Map<String, String> _nombres(BuildContext context) {
  final t = AppLocalizations.of(context)!;
  return {
    'CONO_PRIMERA_PILDORA': t.logroPrimeraPildora,
    'CONO_PRIMER_ACIERTO': t.logroPrimerAcierto,
    'CONO_RACHA_3': t.logroRacha3,
    'CONO_RACHA_7': t.logroRacha7,
    'CONO_RACHA_30': t.logroRacha30,
    'CONO_PILDORAS_10': t.logroPildoras10,
    'CONO_50_ACIERTOS': t.logroAciertos50,
    'CONO_NIVEL_COMPLETO': t.logroNivelCompleto,
    'CONO_TRES_RAMAS': t.logroTresRamas,
  };
}

Map<String, String> _descripciones(BuildContext context) {
  final t = AppLocalizations.of(context)!;
  return {
    'CONO_PRIMERA_PILDORA': t.logroDescPrimeraPildora,
    'CONO_PRIMER_ACIERTO': t.logroDescPrimerAcierto,
    'CONO_RACHA_3': t.logroDescRacha3,
    'CONO_RACHA_7': t.logroDescRacha7,
    'CONO_RACHA_30': t.logroDescRacha30,
    'CONO_PILDORAS_10': t.logroDescPildoras10,
    'CONO_50_ACIERTOS': t.logroDescAciertos50,
    'CONO_NIVEL_COMPLETO': t.logroDescNivelCompleto,
    'CONO_TRES_RAMAS': t.logroDescTresRamas,
  };
}
