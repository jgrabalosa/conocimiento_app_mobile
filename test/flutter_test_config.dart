import 'dart:async';

import 'package:google_fonts/google_fonts.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Las fuentes van empaquetadas: en los tests no hay red para bajarlas.
  GoogleFonts.config.allowRuntimeFetching = false;
  await testMain();
}
