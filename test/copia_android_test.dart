import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String manifiesto;

  setUpAll(() {
    manifiesto = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
  });

  group('copia de seguridad de Android (T-167 de Norday Habits)', () {
    const preferencias =
        '<exclude domain="sharedpref" path="FlutterSharedPreferences.xml"/>';
    const seguro =
        '<exclude domain="sharedpref" path="FlutterSecureStorage.xml"/>';

    String bloque(String xml, String etiqueta) {
      final inicio = xml.indexOf('<$etiqueta>');
      final fin = xml.indexOf('</$etiqueta>');
      expect(inicio, isNonNegative, reason: 'falta <$etiqueta>');
      expect(fin, greaterThan(inicio));
      return xml.substring(inicio, fin);
    }

    test('<application> apunta a los dos ficheros de reglas', () {
      final aplicacion = manifiesto.substring(
        manifiesto.indexOf('<application'),
        manifiesto.indexOf('</application>'),
      );
      expect(
        aplicacion,
        contains('android:dataExtractionRules="@xml/copia_android_12"'),
      );
      expect(
        aplicacion,
        contains('android:fullBackupContent="@xml/copia_android_antiguo"'),
      );
    });

    test('Android 12: excluye las preferencias y el almacén seguro', () {
      final xml = File(
        'android/app/src/main/res/xml/copia_android_12.xml',
      ).readAsStringSync();
      for (final etiqueta in ['cloud-backup', 'device-transfer']) {
        final b = bloque(xml, etiqueta);
        expect(b, contains(preferencias), reason: etiqueta);
        expect(b, contains(seguro), reason: etiqueta);
      }
    });

    test('Android 11 o anterior: excluye las preferencias y el seguro', () {
      final xml = File(
        'android/app/src/main/res/xml/copia_android_antiguo.xml',
      ).readAsStringSync();
      final b = bloque(xml, 'full-backup-content');
      expect(b, contains(preferencias));
      expect(b, contains(seguro));
    });
  });
}
