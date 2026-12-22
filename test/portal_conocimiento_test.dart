import 'package:conocimiento_app_mobile/models/preferencia_categoria.dart';
import 'package:conocimiento_app_mobile/screens/entrada_screen.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/ramas_screen.dart';
import 'package:conocimiento_app_mobile/widgets/portal_conocimiento.dart';
import 'package:flutter_test/flutter_test.dart';

import 'montaje.dart';

PreferenciaCategoria _pref(String estado) =>
    PreferenciaCategoria(categoriaId: 1, nombre: 'Mente', estado: estado);

void main() {
  testWidgets('con una categoría en QUIERE abre el shell', (tester) async {
    final m = Montaje();
    m.api.preferenciasDadas = [_pref('QUIERE')];
    await tester.pumpWidget(m.app(const PortalConocimiento()));
    await asentar(tester);

    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(RamasScreen), findsNothing);
    expect(m.api.llamadas.where((l) => l == 'preferencias'), hasLength(1));
  });

  testWidgets('la primera vez activa todas las ramas sin preguntar y abre la '
      'primera píldora', (tester) async {
    final m = Montaje();
    m.api.preferenciasDadas = [
      _pref('NEUTRAL'),
      PreferenciaCategoria(categoriaId: 2, nombre: 'Otra', estado: 'NEUTRAL'),
    ];
    await tester.pumpWidget(m.app(const PortalConocimiento()));
    await asentar(tester);

    expect(find.byType(RamasScreen), findsNothing);
    // Tapado por la entrada, que es lo que se abre ahora.
    final shell = find.byType(HomeShell, skipOffstage: false);
    expect(tester.widget<HomeShell>(shell).abrirPrimera, true);
    expect(find.byType(EntradaScreen), findsOneWidget);
    expect(m.api.preferenciasGuardadas.single.map((p) => p.estado), [
      'QUIERE',
      'QUIERE',
    ]);
  });

  testWidgets('quien ya las tiene no las vuelve a guardar', (tester) async {
    final m = Montaje();
    m.api.preferenciasDadas = [
      _pref('QUIERE'),
      PreferenciaCategoria(categoriaId: 2, nombre: 'Otra', estado: 'NO_QUIERE'),
    ];
    await tester.pumpWidget(m.app(const PortalConocimiento()));
    await asentar(tester);
    expect(m.api.preferenciasGuardadas, isEmpty);
    expect(
      tester.widget<HomeShell>(find.byType(HomeShell)).abrirPrimera,
      false,
    );
  });

  testWidgets('sin ramas en el servidor entra igual, sin guardar nada', (
    tester,
  ) async {
    final m = Montaje();
    await tester.pumpWidget(m.app(const PortalConocimiento()));
    await asentar(tester);
    expect(find.byType(HomeShell, skipOffstage: false), findsOneWidget);
    expect(m.api.preferenciasGuardadas, isEmpty);
  });

  testWidgets('si falla al activarlas, Reintentar lo arregla', (tester) async {
    final m = Montaje();
    m.api.preferenciasDadas = [_pref('NEUTRAL')];
    m.api.errores['guardarPreferencias'] = sinRed;
    await tester.pumpWidget(m.app(const PortalConocimiento()));
    await asentar(tester);
    expect(find.byType(HomeShell), findsNothing);
    m.api.errores.remove('guardarPreferencias');
    await tester.tap(find.text((await textos()).errorReintentar));
    await asentar(tester);
    expect(find.byType(HomeShell, skipOffstage: false), findsOneWidget);
  });

  testWidgets('sin red enseña el error y Reintentar lo arregla', (
    tester,
  ) async {
    final m = Montaje();
    m.api.errores['preferencias'] = sinRed;
    m.api.preferenciasDadas = [_pref('QUIERE')];
    await tester.pumpWidget(m.app(const PortalConocimiento()));
    await asentar(tester);
    final t = await textos();

    expect(find.byType(HomeShell), findsNothing);
    expect(find.text(t.errorReintentar), findsOneWidget);

    m.api.errores.remove('preferencias');
    await tester.tap(find.text(t.errorReintentar));
    await asentar(tester);

    expect(find.byType(HomeShell), findsOneWidget);
  });
}
