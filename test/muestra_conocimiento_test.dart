import 'package:conocimiento_app_mobile/l10n/app_localizations.dart';
import 'package:conocimiento_app_mobile/l10n/textos_conocimiento.dart';
import 'package:conocimiento_app_mobile/widgets/muestra_conocimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';
import 'package:norday_flutter_core/widgets/preview_identidad_tienda.dart';

/// La muestra de una identidad enseña Match, no los hábitos de Habits.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  setUp(registrarTextosConocimiento);
  tearDown(TextosApp.reiniciar);

  for (final id in catalogoIdentidades.values) {
    for (final escala in [1.0, 2.0]) {
      testWidgets(
        '${id.nombre} a 320 y letra ×$escala: la carta y sus botones, '
        'sin desbordes',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('es'),
              localizationsDelegates: [
                ...AppLocalizations.localizationsDelegates,
                NordayCoreLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.deTema(temaEquipadoNotifier.value),
              builder: (context, app) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(escala)),
                child: app!,
              ),
              home: Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [MaquetaPreviewIdentidad(identidad: id)],
                ),
              ),
            ),
          );
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(find.byType(MuestraConocimiento), findsOneWidget);
          expect(find.text('Una idea buena en unos minutos'), findsOneWidget);
          expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
          expect(find.byIcon(Icons.close_rounded), findsOneWidget);
          expect(find.text('Beber agua'), findsNothing);
        },
      );
    }
  }
}
