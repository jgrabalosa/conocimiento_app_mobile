import 'package:conocimiento_app_mobile/services/que_toca.dart';
import 'package:flutter_test/flutter_test.dart';

EstadoEntrada _e({
  bool primerDia = false,
  bool avisosPreguntados = true,
  bool permisoDado = false,
  bool identidadPendiente = false,
  bool encuestaPendiente = false,
  bool invitado = false,
  int racha = 0,
  bool ofrecidaCon3 = false,
  bool ofrecidaCon7 = false,
  bool guardarHoy = false,
  bool avisosOtraVezHecha = false,
}) => EstadoEntrada(
  primerDia: primerDia,
  avisosPreguntados: avisosPreguntados,
  permisoDado: permisoDado,
  identidadPendiente: identidadPendiente,
  encuestaPendiente: encuestaPendiente,
  invitado: invitado,
  racha: racha,
  ofrecidaCon3: ofrecidaCon3,
  ofrecidaCon7: ofrecidaCon7,
  guardarHoy: guardarHoy,
  avisosOtraVezHecha: avisosOtraVezHecha,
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

  group('guardar la cuenta', () {
    test('invitado: con 3 y con 7 días, no con 2, 5 ni 6', () {
      expect(queToca(_e(invitado: true, racha: 2)), isNull);
      expect(queToca(_e(invitado: true, racha: 3)), Peticion.guardar);
      expect(queToca(_e(invitado: true, racha: 5)), Peticion.guardar);
      expect(queToca(_e(invitado: true, racha: 7)), Peticion.guardar);
      expect(queToca(_e(invitado: true, racha: 9)), Peticion.guardar);
    });

    // Con el permiso dado, los avisos otra vez no se cruzan.
    test('con la de 3 ya ofrecida, espera a los 7', () {
      expect(
        queToca(
          _e(invitado: true, racha: 5, ofrecidaCon3: true, permisoDado: true),
        ),
        isNull,
      );
      expect(
        queToca(
          _e(invitado: true, racha: 7, ofrecidaCon3: true, permisoDado: true),
        ),
        Peticion.guardar,
      );
    });

    test('con la de 7 ya ofrecida, no más', () {
      expect(
        queToca(
          _e(invitado: true, racha: 9, ofrecidaCon7: true, permisoDado: true),
        ),
        isNull,
      );
    });

    test('si la de 3 no salió y la racha ya es 7, sale la de 7 y no más', () {
      expect(
        queToca(
          _e(invitado: true, racha: 7, ofrecidaCon7: true, permisoDado: true),
        ),
        isNull,
      );
      expect(
        queToca(
          _e(
            invitado: true,
            racha: 8,
            ofrecidaCon3: true,
            ofrecidaCon7: true,
            permisoDado: true,
          ),
        ),
        isNull,
      );
    });

    test('con cuenta, nunca', () {
      expect(queToca(_e(racha: 3, permisoDado: true)), isNull);
      expect(queToca(_e(racha: 9, permisoDado: true)), isNull);
    });

    test('el primer día, nada; los avisos van antes', () {
      expect(queToca(_e(invitado: true, racha: 3, primerDia: true)), isNull);
      expect(
        queToca(_e(invitado: true, racha: 3, avisosPreguntados: false)),
        Peticion.avisos,
      );
    });

    test('va antes que la identidad y la encuesta', () {
      expect(
        queToca(
          _e(
            invitado: true,
            racha: 3,
            identidadPendiente: true,
            encuestaPendiente: true,
          ),
        ),
        Peticion.guardar,
      );
    });
  });

  group('avisos otra vez', () {
    test('dijo que no, sin permiso y con 3 días', () {
      expect(queToca(_e(racha: 3)), Peticion.avisosOtraVez);
      expect(queToca(_e(racha: 2)), isNull);
    });

    test('solo una vez', () {
      expect(queToca(_e(racha: 4, avisosOtraVezHecha: true)), isNull);
    });

    test('con el permiso ya dado, no', () {
      expect(queToca(_e(racha: 3, permisoDado: true)), isNull);
    });

    test('el mismo día que se ofreció guardar, no; al siguiente, sí', () {
      expect(
        queToca(_e(invitado: true, racha: 3)),
        Peticion.guardar,
        reason: 'ese día se ofrece guardar',
      );
      expect(
        queToca(
          _e(invitado: true, racha: 4, ofrecidaCon3: true, guardarHoy: true),
        ),
        isNull,
      );
      expect(
        queToca(_e(invitado: true, racha: 5, ofrecidaCon3: true)),
        Peticion.avisosOtraVez,
      );
    });

    test('el primer día, nada', () {
      expect(queToca(_e(racha: 3, primerDia: true)), isNull);
    });

    test('va antes que la identidad y la encuesta', () {
      expect(
        queToca(
          _e(racha: 3, identidadPendiente: true, encuestaPendiente: true),
        ),
        Peticion.avisosOtraVez,
      );
    });
  });
}
