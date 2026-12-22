import 'package:conocimiento_app_mobile/services/que_toca.dart';
import 'package:flutter_test/flutter_test.dart';

EstadoEntrada _e({
  bool primerDia = false,
  bool avisosPreguntados = true,
  bool permisoDado = false,
  bool identidadPendiente = false,
  bool encuestaPendiente = false,
}) => EstadoEntrada(
  primerDia: primerDia,
  avisosPreguntados: avisosPreguntados,
  permisoDado: permisoDado,
  identidadPendiente: identidadPendiente,
  encuestaPendiente: encuestaPendiente,
);

void main() {
  test('sin preguntar y sin permiso, los avisos, también el primer día', () {
    expect(
      queToca(_e(avisosPreguntados: false, primerDia: true)),
      Peticion.avisos,
    );
    expect(
      queToca(
        _e(
          avisosPreguntados: false,
          identidadPendiente: true,
          encuestaPendiente: true,
        ),
      ),
      Peticion.avisos,
    );
  });

  test('con el permiso dado o ya preguntado, nunca los avisos', () {
    expect(queToca(_e(avisosPreguntados: false, permisoDado: true)), isNull);
    expect(queToca(_e(avisosPreguntados: true)), isNull);
  });

  test('el primer día, nada más', () {
    expect(
      queToca(
        _e(primerDia: true, identidadPendiente: true, encuestaPendiente: true),
      ),
      isNull,
    );
  });

  test('otro día, primero la identidad', () {
    expect(
      queToca(_e(identidadPendiente: true, encuestaPendiente: true)),
      Peticion.identidad,
    );
  });

  test('otro día, sin identidad pendiente, la encuesta', () {
    expect(queToca(_e(encuestaPendiente: true)), Peticion.comoNosConociste);
  });

  test('otro día, sin nada pendiente, nada', () {
    expect(queToca(_e()), isNull);
  });
}
