import 'package:conocimiento_app_mobile/models/guion_dibujo.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/screens/pildora_screen.dart';
import 'package:conocimiento_app_mobile/services/ajustes_lectura.dart';
import 'package:conocimiento_app_mobile/theme/color_rama.dart';
import 'package:conocimiento_app_mobile/widgets/escena_propia.dart';
import 'package:conocimiento_app_mobile/widgets/pagina_por_pasos.dart';
import 'package:conocimiento_app_mobile/widgets/visual_animado.dart';
import 'package:conocimiento_app_mobile/widgets/visual_pildora.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:norday_conocimiento_dibujos/norday_conocimiento_dibujos.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'montaje.dart';

Finder clave(String k) => find.byKey(ValueKey(k));

/// Un dibujo que apunta lo que le piden. Se toca por debajo de la mitad.
class DibujoDePrueba extends ChangeNotifier implements DibujoPropio {
  static DibujoDePrueba? ultimo;
  static int hechos = 0;

  DibujoDePrueba() {
    ultimo = this;
    hechos++;
  }

  final List<String> pedido = [];
  final List<String> dedo = [];
  double reloj = 0;
  bool cerrado = false;
  bool solo = false;
  bool _quieto = false;
  (int, int) _donde = (-1, -1);

  @override
  void pon(int tarjeta, int paso, bool entero) {
    _donde = (tarjeta, paso);
    pedido.add('$tarjeta.$paso${entero ? ' entero' : ''}');
    notifyListeners();
  }

  @override
  double dura(int tarjeta, int paso) => 0.5;

  @override
  void avanza(double segundos) {
    reloj += segundos;
    notifyListeners();
  }

  /// Un color por tarjeta, para saber cuál se ve.
  static Color color(int tarjeta) => Color(0xFF000000 + 0x40 * (tarjeta + 1));

  @override
  void pinta(Canvas lienzo, Size lado) =>
      lienzo.drawRect(Offset.zero & lado, Paint()..color = color(_donde.$1));

  @override
  String pista() => switch (_donde.$2) {
    1 when dedo.isEmpty => 'Toca abajo.',
    1 => 'Otra vez, o sigue.',
    _ => '',
  };

  @override
  bool baja(double x, double y) {
    if (_donde.$2 != 1 || y < 128) return false;
    dedo.add('baja ${x.round()} ${y.round()}');
    return true;
  }

  @override
  void mueve(double x, double y) => dedo.add('mueve ${x.round()}');

  @override
  void sube(double x, double y) => dedo.add('sube');

  @override
  bool pasaSolo(int tarjeta, int paso) => solo && paso == 0;

  @override
  set quieto(bool valor) => _quieto = valor;
  bool get quieto => _quieto;

  @override
  void dispose() {
    cerrado = true;
    super.dispose();
  }
}

String animacion(int tarjeta, {String nombre = 'prueba'}) =>
    '{"v":"5","fr":60,"ip":0,"op":90,"w":360,"h":256,'
    '"layers":[{"ty":3,"ip":0,"op":90,"st":0,"ks":{}}],"markers":['
    '{"cm":"paso-1","tm":0,"dr":30},{"cm":"paso-2","tm":30,"dr":30},'
    '{"cm":"paso-3","tm":60,"dr":30}],'
    '"dibujo":{"nombre":"$nombre","tarjeta":$tarjeta}}';

/// Dos tarjetas del mismo dibujo entre las de siempre.
PildoraCompleta pildora({String nombre = 'prueba'}) {
  final p = pildoraPrueba();
  return PildoraCompleta(
    resumen: p.resumen,
    tarjetas: [
      p.tarjetas.first,
      for (final (i, titulo) in ['Mil monedas', 'Y ocho genios'].indexed)
        Tarjeta(
          orden: 2 + i,
          texto: '## $titulo\n\nUno $i.\n\nDos $i.\n\nTres $i.',
          visualSvg: svgPrueba,
          visualAnimado: animacion(i + 1, nombre: nombre),
        ),
      ...p.tarjetas.skip(1),
    ],
  );
}

Future<void> abrir(
  WidgetTester tester, {
  String nombre = 'prueba',
  Papel papel = Papel.aJuego,
}) async {
  DibujoDePrueba.hechos = 0;
  final m = Montaje();
  m.api.pildorasDadas = {3: pildora(nombre: nombre)};
  m.servicios.lectura.value = AjustesLectura(papel: papel);
  await tester.pumpWidget(
    m.app(
      const PildoraScreen(
        pildoraId: 3,
        dibujos: {'prueba': DibujoDePrueba.new},
      ),
    ),
  );
  await asentar(tester);
  await tester.tap(clave('pildora_siguiente'));
  await contar(tester);
}

DibujoDePrueba get dibujo => DibujoDePrueba.ultimo!;

String pista(WidgetTester tester) =>
    tester.widget<Text>(clave('pasos_pista').first).data!;

Future<void> tocar(WidgetTester tester, Finder donde) async {
  await tester.tap(donde);
  await contar(tester);
}

/// Deja que se lea la frase y el dibujo acabe su paso.
Future<void> contar(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await asentar(tester);
  }
}

/// Un punto del dibujo, que mide 360 × 256.
Offset punto(WidgetTester tester, double x, double y) {
  final r = tester.getRect(clave('escena_propia'));
  return r.topLeft + Offset(r.width * x / 360, r.height * y / 256);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('qué dibujo pide una animación', () {
    final pedido = DibujoPedido.leer(animacion(2))!;
    expect((pedido.nombre, pedido.tarjeta), ('prueba', 1));
    expect(DibujoPedido.leer(animacionPorPasos()), isNull);
    expect(DibujoPedido.leer('{"dibujo":{"nombre":"x"}}'), isNull);
    expect(DibujoPedido.leer('{"dibujo":{"nombre":"x","tarjeta":0}}'), isNull);
    expect(DibujoPedido.leer('{"dibujo":'), isNull);
  });

  testWidgets('cada toque pide el paso siguiente, y es uno para toda la '
      'píldora', (tester) async {
    pantalla(tester);
    await abrir(tester);
    expect(dibujo.pedido, ['0.0']);
    expect(dibujo.reloj, greaterThan(0.5));
    await tocar(tester, find.text('Mil monedas'));
    await tocar(tester, clave('pildora_siguiente'));
    expect(dibujo.pedido, ['0.0', '0.1', '0.2']);
    await tocar(tester, clave('pildora_siguiente'));
    expect(find.text('Y ocho genios'), findsOneWidget);
    expect(dibujo.pedido.last, '1.0');
    expect(DibujoDePrueba.hechos, 1);
  });

  testWidgets(
    'el dibujo espera a que se empiece a leer la frase, y si se toca no '
    'espera',
    (tester) async {
      pantalla(tester);
      await abrir(tester);
      await tester.tap(clave('pildora_siguiente'));
      await tester.pump();
      final antes = dibujo.reloj;
      expect(dibujo.pedido.last, '0.1');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(dibujo.reloj, antes);
      await tester.tapAt(punto(tester, 90, 200));
      await tester.pump(const Duration(milliseconds: 100));
      expect(dibujo.reloj, closeTo(antes + 0.1, 0.001));
      await contar(tester);
    },
  );

  testWidgets('atrás sale ya contado', (tester) async {
    pantalla(tester);
    await abrir(tester);
    await tocar(tester, clave('pildora_siguiente'));
    await tocar(tester, clave('pildora_anterior'));
    expect(dibujo.pedido.last, '0.0 entero');
  });

  testWidgets('al pasar de tarjeta, la de antes se queda como estaba', (
    tester,
  ) async {
    pantalla(tester);
    await abrir(tester);
    await tocar(tester, clave('pildora_siguiente'));
    await tocar(tester, clave('pildora_siguiente'));
    await tester.tap(clave('pildora_siguiente'));
    await tester.pump();
    // A medio pasar se ven las dos, y cada una pinta lo suyo.
    await tester.pump(const Duration(milliseconds: 250));
    expect(dibujo.pedido.last, '1.0');
    final escenas = clave('escena_propia');
    expect(escenas, findsNWidgets(2));
    expect(
      tester.renderObject(escenas.first),
      paints..something((que, _) => que == #drawPicture),
    );
    expect(
      tester.renderObject(escenas.last),
      paints..rect(color: DibujoDePrueba.color(1)),
    );
    await asentar(tester);
  });

  testWidgets('el dedo es del dibujo cuando lo quiere; si no, sigue', (
    tester,
  ) async {
    pantalla(tester);
    await abrir(tester);
    expect(pista(tester), 'Toca donde quieras para seguir.');
    await tester.tapAt(punto(tester, 180, 200));
    await asentar(tester);
    expect(dibujo.pedido.last, '0.1');
    expect(pista(tester), 'Toca abajo.');
    final gesto = await tester.startGesture(punto(tester, 90, 200));
    await gesto.moveTo(punto(tester, 300, 200));
    await gesto.up();
    await asentar(tester);
    expect(dibujo.dedo, ['baja 90 200', 'mueve 300', 'sube']);
    // Ni ha pasado de paso ni de tarjeta.
    expect(dibujo.pedido.last, '0.1');
    expect(pista(tester), 'Otra vez, o sigue.');
    await tester.tapAt(punto(tester, 180, 40));
    await asentar(tester);
    expect(dibujo.pedido.last, '0.2');
    expect(pista(tester), 'Toca donde quieras para seguir.');
  });

  testWidgets('con el juego pendiente, un toque fuera no pasa de paso; recién '
      'jugado, el segundo toque tampoco', (tester) async {
    pantalla(tester);
    await abrir(tester);
    await tester.tapAt(punto(tester, 180, 200));
    await asentar(tester);
    expect(pista(tester), 'Toca abajo.');
    await tester.tapAt(punto(tester, 180, 40));
    await asentar(tester);
    expect(dibujo.pedido.last, '0.1');
    expect(dibujo.dedo, isEmpty);
    // Se juega, y a los 200 ms se toca otra vez donde el dibujo no lo quiere.
    await tester.tapAt(punto(tester, 90, 200));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tapAt(punto(tester, 180, 40));
    await tester.pump(const Duration(milliseconds: 100));
    expect(dibujo.pedido.last, '0.1');
    // Visto lo que ha pasado, sigue.
    await asentar(tester);
    await tester.tapAt(punto(tester, 180, 40));
    await asentar(tester);
    expect(dibujo.pedido.last, '0.2');
  });

  testWidgets('un paso que pasa solo, pasa al acabar y una vez', (
    tester,
  ) async {
    pantalla(tester);
    await abrir(tester);
    dibujo.solo = true;
    await tocar(tester, clave('pildora_siguiente'));
    await tocar(tester, clave('pildora_siguiente'));
    await tocar(tester, clave('pildora_siguiente'));
    expect(dibujo.pedido.last, '1.1');
    await tester.pump(const Duration(seconds: 2));
    expect(dibujo.pedido.last, '1.1');
  });

  testWidgets('con «reducir movimiento», cada paso sale acabado', (
    tester,
  ) async {
    pantalla(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await abrir(tester);
    expect(dibujo.quieto, isTrue);
    expect(dibujo.pedido, ['0.0 entero']);
  });

  testWidgets('al cerrar la píldora se cierra', (tester) async {
    pantalla(tester);
    await abrir(tester);
    final d = dibujo;
    await tester.pumpWidget(const SizedBox());
    expect(d.cerrado, isTrue);
  });

  testWidgets('en una versión que no lo lleva, sale el dibujo quieto y todo el '
      'texto', (tester) async {
    pantalla(tester);
    await abrir(tester, nombre: 'otra');
    expect(find.byType(PaginaPorPasos), findsNothing);
    expect(find.byType(VisualAnimado), findsOneWidget);
    expect(find.byType(VisualPildora), findsOneWidget);
    expect(clave('visual_pausar'), findsNothing);
    expect(find.textContaining('Tres 0.'), findsOneWidget);
  });

  testWidgets('la noche es la suya en cualquier papel', (tester) async {
    for (final papel in [Papel.claro, Papel.oscuro]) {
      pantalla(tester);
      await abrir(tester, papel: papel);
      final fondo = tester.widget<Container>(
        find
            .ancestor(
              of: find.byType(EscenaPropia),
              matching: find.byType(Container),
            )
            .first,
      );
      expect((fondo.decoration! as ShapeDecoration).color, fondoEscena);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
