import 'package:conocimiento_app_mobile/l10n/logros_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import 'montaje.dart';

void main() {
  testWidgets('los 26 logros tienen nombre y descripción propios', (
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

    expect(codigosLogrosConocimiento, hasLength(26));
    expect(codigosLogrosConocimiento.toSet(), hasLength(26));
    for (final codigo in codigosLogrosConocimiento) {
      final nombre = CatalogosCore.logro(contexto, codigo, 'x');
      final desc = CatalogosCore.logroDescripcion(contexto, codigo, 'x');
      expect(nombre, isNot('x'), reason: codigo);
      expect(nombre, isNot(codigo), reason: codigo);
      expect(desc, isNot('x'), reason: codigo);
      expect(desc, isNot(codigo), reason: codigo);
    }
    // Dos logros con el mismo nombre no se distinguirían en la lista.
    expect(
      codigosLogrosConocimiento
          .map((c) => CatalogosCore.logro(contexto, c, 'x'))
          .toSet(),
      hasLength(26),
    );
    expect(CatalogosCore.logro(contexto, 'CONO_INVENTADO', 'x'), 'x');
    expect(
      CatalogosCore.logroDescripcion(contexto, 'CONO_INVENTADO', 'y'),
      'y',
    );
  });
}
