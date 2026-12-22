import 'package:conocimiento_app_mobile/models/preferencia_categoria.dart';
import 'package:conocimiento_app_mobile/screens/home_shell.dart';
import 'package:conocimiento_app_mobile/screens/onboarding_categorias_screen.dart';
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
    expect(find.byType(OnboardingCategoriasScreen), findsNothing);
    expect(m.api.llamadas.where((l) => l == 'preferencias'), hasLength(1));
  });

  testWidgets('sin ninguna en QUIERE abre el onboarding', (tester) async {
    final m = Montaje();
    m.api.preferenciasDadas = [_pref('NEUTRAL')];
    await tester.pumpWidget(m.app(const PortalConocimiento()));
    await asentar(tester);

    expect(find.byType(OnboardingCategoriasScreen), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);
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
