import 'package:flutter/foundation.dart';

/// La cara de Nori según el servidor (`estado` de su respuesta). `null` hasta
/// que llega, o si el usuario cambia.
final ValueNotifier<String?> estadoNoriNotifier = ValueNotifier<String?>(null);
