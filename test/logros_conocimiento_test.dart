import 'package:conocimiento_app_mobile/l10n/logros_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

void main() {
  testWidgets('los nueve logros tienen nombre y descripción propios', (
    tester,
  ) async {
    registrarLogrosConocimiento();
    final m = Montaje();
    late BuildContext contexto;
    await tester.pumpWidget(
      m.app(
        Builder(
          builder: (c) {
            contexto = c;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(codigosLogrosConocimiento, hasLength(9));
    expect(codigosLogrosConocimiento.toSet(), hasLength(9));
    for (final codigo in codigosLogrosConocimiento) {
      final nombre = CatalogosCore.logro(contexto, codigo, 'x');
      final desc = CatalogosCore.logroDescripcion(contexto, codigo, 'x');
      expect(nombre, isNot('x'), reason: codigo);
      expect(nombre, isNot(codigo), reason: codigo);
      expect(desc, isNot('x'), reason: codigo);
      expect(desc, isNot(codigo), reason: codigo);
    }
    expect(CatalogosCore.logro(contexto, 'CONO_INVENTADO', 'x'), 'x');
    expect(
      CatalogosCore.logroDescripcion(contexto, 'CONO_INVENTADO', 'y'),
      'y',
    );
  });
}
