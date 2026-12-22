import 'package:flutter/widgets.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'app_localizations.dart';

/// Los códigos de logro de esta app, los mismos que manda el backend.
const List<String> codigosLogrosConocimiento = [
  'CONO_PRIMERA_PILDORA',
  'CONO_PRIMER_ACIERTO',
  'CONO_PRIMER_REPASO',
  'CONO_RACHA_3',
  'CONO_RACHA_7',
  'CONO_RACHA_30',
  'CONO_DIAS_15',
  'CONO_DIAS_40',
  'CONO_DIAS_100',
  'CONO_DE_VUELTA',
  'CONO_PRIMERA_A_7_DIAS',
  'CONO_MEMORIA_10',
  'CONO_MEMORIA_25',
  'CONO_MEMORIA_40',
  'CONO_DEL_FALLO',
  'CONO_50_ACIERTOS',
  'CONO_150_ACIERTOS',
  'CONO_300_ACIERTOS',
  'CONO_PILDORAS_10',
  'CONO_PILDORAS_20',
  'CONO_PILDORAS_30',
  'CONO_NIVEL_COMPLETO',
  'CONO_RUTAS_1',
  'CONO_RUTAS_3',
  'CONO_TRES_RAMAS',
  'CONO_RELECTURA',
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
    'CONO_PRIMER_REPASO': t.logroPrimerRepaso,
    'CONO_RACHA_3': t.logroRacha3,
    'CONO_RACHA_7': t.logroRacha7,
    'CONO_RACHA_30': t.logroRacha30,
    'CONO_DIAS_15': t.logroDias15,
    'CONO_DIAS_40': t.logroDias40,
    'CONO_DIAS_100': t.logroDias100,
    'CONO_DE_VUELTA': t.logroDeVuelta,
    'CONO_PRIMERA_A_7_DIAS': t.logroPrimeraA7Dias,
    'CONO_MEMORIA_10': t.logroMemoria10,
    'CONO_MEMORIA_25': t.logroMemoria25,
    'CONO_MEMORIA_40': t.logroMemoria40,
    'CONO_DEL_FALLO': t.logroDelFallo,
    'CONO_50_ACIERTOS': t.logroAciertos50,
    'CONO_150_ACIERTOS': t.logroAciertos150,
    'CONO_300_ACIERTOS': t.logroAciertos300,
    'CONO_PILDORAS_10': t.logroPildoras10,
    'CONO_PILDORAS_20': t.logroPildoras20,
    'CONO_PILDORAS_30': t.logroPildoras30,
    'CONO_NIVEL_COMPLETO': t.logroNivelCompleto,
    'CONO_RUTAS_1': t.logroRutas1,
    'CONO_RUTAS_3': t.logroRutas3,
    'CONO_TRES_RAMAS': t.logroTresRamas,
    'CONO_RELECTURA': t.logroRelectura,
  };
}

Map<String, String> _descripciones(BuildContext context) {
  final t = AppLocalizations.of(context)!;
  return {
    'CONO_PRIMERA_PILDORA': t.logroDescPrimeraPildora,
    'CONO_PRIMER_ACIERTO': t.logroDescPrimerAcierto,
    'CONO_PRIMER_REPASO': t.logroDescPrimerRepaso,
    'CONO_RACHA_3': t.logroDescRacha3,
    'CONO_RACHA_7': t.logroDescRacha7,
    'CONO_RACHA_30': t.logroDescRacha30,
    'CONO_DIAS_15': t.logroDescDias15,
    'CONO_DIAS_40': t.logroDescDias40,
    'CONO_DIAS_100': t.logroDescDias100,
    'CONO_DE_VUELTA': t.logroDescDeVuelta,
    'CONO_PRIMERA_A_7_DIAS': t.logroDescPrimeraA7Dias,
    'CONO_MEMORIA_10': t.logroDescMemoria10,
    'CONO_MEMORIA_25': t.logroDescMemoria25,
    'CONO_MEMORIA_40': t.logroDescMemoria40,
    'CONO_DEL_FALLO': t.logroDescDelFallo,
    'CONO_50_ACIERTOS': t.logroDescAciertos50,
    'CONO_150_ACIERTOS': t.logroDescAciertos150,
    'CONO_300_ACIERTOS': t.logroDescAciertos300,
    'CONO_PILDORAS_10': t.logroDescPildoras10,
    'CONO_PILDORAS_20': t.logroDescPildoras20,
    'CONO_PILDORAS_30': t.logroDescPildoras30,
    'CONO_NIVEL_COMPLETO': t.logroDescNivelCompleto,
    'CONO_RUTAS_1': t.logroDescRutas1,
    'CONO_RUTAS_3': t.logroDescRutas3,
    'CONO_TRES_RAMAS': t.logroDescTresRamas,
    'CONO_RELECTURA': t.logroDescRelectura,
  };
}
