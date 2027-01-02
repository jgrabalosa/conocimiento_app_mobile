import 'dart:convert';

import 'package:conocimiento_app_mobile/models/biblioteca.dart';
import 'package:conocimiento_app_mobile/models/match.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/reto.dart';
import 'package:conocimiento_app_mobile/models/temas.dart';

const ramaPrueba = RamaRef(
  id: 1,
  codigo: 'mente',
  nombre: 'Mente',
  icono: '🧠',
  color: '#8C7BD6',
);

const rutaRefPrueba = RutaRef(id: 4, titulo: 'Cómo funciona lo cotidiano');

PildoraResumen resumenPrueba({
  int id = 3,
  String? titulo,
  String? gancho,
  EstadoPildora estado = EstadoPildora.nueva,
  bool guardada = false,
  int nivel = 1,
  RamaRef? rama = ramaPrueba,
}) => PildoraResumen(
  id: id,
  titulo: titulo ?? 'Por qué bostezan las farolas',
  gancho: gancho ?? 'Una pregunta absurda con una respuesta que no lo es.',
  nivel: nivel,
  minutos: 2,
  rama: rama,
  ruta: rutaRefPrueba,
  estado: estado,
  guardada: guardada,
);

/// Tres opciones; la correcta es la 1.
Reto retoPrueba({int id = 9}) => Reto(
  id: id,
  enunciado: '¿Qué hace una farola cuando nadie la mira?',
  opciones: const ['Bosteza', 'Alumbra', 'Se apaga sola'],
);

const subtemaPrueba = CuentaSubtema(
  id: 4,
  titulo: 'Farolas',
  leidas: 3,
  total: 12,
);

/// Tres temas con dos subtemas cada uno (ids 1 a 6). [apagados], los que no
/// quiere.
TemasUsuario temasPrueba({
  bool nuevo = false,
  bool retosActivos = false,
  Set<int> apagados = const {},
}) {
  const nombres = [
    ('filosofia', 'Filosofía', '#D9663F', 'Farolas', 'Bancos del parque'),
    ('productividad', 'Productividad', '#2F8F83', 'Listas cortas', 'Mesas'),
    ('mente', 'Mente', '#8C7BD6', 'Memoria', 'Decisiones pequeñas'),
  ];
  return TemasUsuario(
    nuevo: nuevo,
    retosActivos: retosActivos,
    temas: [
      for (final (i, (codigo, nombre, color, a, b)) in nombres.indexed)
        Tema(
          id: i + 1,
          codigo: codigo,
          nombre: nombre,
          color: color,
          subtemas: [
            for (final (j, titulo) in [a, b].indexed)
              Subtema(
                cuenta: CuentaSubtema(
                  id: i * 2 + j + 1,
                  titulo: titulo,
                  total: 12,
                ),
                elegido: !apagados.contains(i * 2 + j + 1),
              ),
          ],
        ),
    ],
  );
}

TarjetaMatch tarjetaPrueba(
  int id, {
  CuentaSubtema? subtema = subtemaPrueba,
  String? portadaSvg,
  String? libro = 'La farola tranquila',
  String? autor = 'Ana Miga',
  RamaRef? rama = ramaPrueba,
}) => TarjetaMatch(
  pildora: resumenPrueba(
    id: id,
    rama: rama,
    titulo: 'Píldora $id',
    gancho: 'Gancho $id: ¿por qué bostezan las farolas?',
  ),
  libro: libro,
  autor: autor,
  portadaSvg: portadaSvg,
  subtema: subtema,
);

/// [leidas], [porLeer] y [tapadas] celdas seguidas, desde el id [desde].
List<Celda> celdasPrueba({
  int leidas = 0,
  int porLeer = 0,
  int tapadas = 0,
  int desde = 1,
  String? portadaSvg,
}) => [
  for (var i = 0; i < leidas + porLeer + tapadas; i++)
    if (i < leidas + porLeer)
      Celda(
        id: desde + i,
        estado: i < leidas ? EstadoCelda.leida : EstadoCelda.porLeer,
        titulo: 'Píldora ${desde + i}',
        minutos: 2,
        portadaSvg: portadaSvg,
      )
    else
      Celda(id: desde + i, estado: EstadoCelda.tapada),
];

Coleccion coleccionPrueba({
  int id = 4,
  String titulo = 'Farolas',
  bool elegido = true,
  bool retirado = false,
  int leidas = 4,
  int porLeer = 2,
  int tapadas = 6,
  int desde = 1,
  String? portadaSvg,
}) {
  final total = leidas + porLeer + tapadas;
  return Coleccion(
    cuenta: CuentaSubtema(id: id, titulo: titulo, leidas: leidas, total: total),
    elegido: elegido,
    retirado: retirado,
    medallas: [
      for (var c = 1; c <= 4; c++)
        MedallaSubtema(
          cuarto: c,
          pildoras: (total * c / 4).ceil(),
          conseguida: leidas >= (total * c / 4).ceil(),
          logro: 'CONO_SUBTEMA_${id}_$c',
        ),
    ],
    celdas: celdasPrueba(
      leidas: leidas,
      porLeer: porLeer,
      tapadas: tapadas,
      desde: desde,
      portadaSvg: portadaSvg,
    ),
  );
}

const svgPrueba =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 240">'
    '<circle cx="160" cy="120" r="90" fill="none" stroke="currentColor" stroke-width="4"/>'
    '<circle cx="160" cy="60" r="16" fill="#d9663f"/>'
    '<circle cx="160" cy="180" r="16" fill="#27C76F"/>'
    '<text x="160" y="126" font-size="18" text-anchor="middle" fill="currentColor">farola</text>'
    '</svg>';

/// Tres figuras que giran dos segundos, una de cada color (aquí, rojas).
const animacionPrueba =
    '{"v":"5.7.0","fr":30,"ip":0,"op":60,"w":100,"h":100,"nm":"p","ddd":0,"assets":[],"layers":[{"ty":4,"nm":"c","ind":1,"ip":0,"op":60,"st":0,"sr":1,"bm":0,"ks":{"o":{"a":0,"k":100},"r":{"a":1,"k":[{"t":0,"s":[0],"i":{"x":[1],"y":[1]},"o":{"x":[0],"y":[0]}},{"t":60,"s":[360]}]},"p":{"a":0,"k":[50,50,0]},"a":{"a":0,"k":[50,50,0]},"s":{"a":0,"k":[100,100,100]}},"shapes":[{"ty":"gr","nm":"a","it":[{"ty":"rc","d":1,"p":{"a":0,"k":[20,50]},"s":{"a":0,"k":[20,40]},"r":{"a":0,"k":0}},{"ty":"fl","c":{"a":0,"k":[1,0,0,1]},"o":{"a":0,"k":100},"r":1,"nm":"texto"},{"ty":"tr","p":{"a":0,"k":[0,0]},"a":{"a":0,"k":[0,0]},"s":{"a":0,"k":[100,100]},"r":{"a":0,"k":0},"o":{"a":0,"k":100}}]},{"ty":"gr","nm":"b","it":[{"ty":"rc","d":1,"p":{"a":0,"k":[50,50]},"s":{"a":0,"k":[20,40]},"r":{"a":0,"k":0}},{"ty":"st","c":{"a":0,"k":[1,0,0,1]},"o":{"a":0,"k":100},"w":{"a":0,"k":10},"lc":2,"lj":2,"nm":"acento"},{"ty":"tr","p":{"a":0,"k":[0,0]},"a":{"a":0,"k":[0,0]},"s":{"a":0,"k":[100,100]},"r":{"a":0,"k":0},"o":{"a":0,"k":100}}]},{"ty":"gr","nm":"d","it":[{"ty":"rc","d":1,"p":{"a":0,"k":[80,50]},"s":{"a":0,"k":[20,40]},"r":{"a":0,"k":0}},{"ty":"fl","c":{"a":0,"k":[1,0,0,1]},"o":{"a":0,"k":100},"r":1,"nm":"exito"},{"ty":"tr","p":{"a":0,"k":[0,0]},"a":{"a":0,"k":[0,0]},"s":{"a":0,"k":[100,100]},"r":{"a":0,"k":0},"o":{"a":0,"k":100}}]}]}]}';

PildoraCompleta pildoraPrueba({
  int id = 3,
  bool leida = false,
  Reto? retoInmediato,
  EstadoPildora estado = EstadoPildora.nueva,
  bool guardada = false,
  String? visualSvg,
  String? visualApertura,
  String? visualAnimado,
  String? aperturaAnimada,
  String? audioUrl,
  int? audioSegundos,
  String? pregunta,
}) => PildoraCompleta(
  audioUrl: audioUrl,
  audioSegundos: audioSegundos,
  resumen: resumenPrueba(id: id, estado: estado, guardada: guardada),
  leida: leida,
  retoInmediato: retoInmediato,
  autores: const ['Ana Miga', 'Bruno Harina', 'Carla Levadura'],
  fuentes: const [
    Fuente(titulo: 'La farola tranquila', autor: 'Ana Miga', anio: 2019),
  ],
  tarjetas: [
    Tarjeta(
      orden: 1,
      tipo: TipoTarjeta.noriApertura,
      texto: 'He bostezado yo y ahora no para la calle entera.',
      visualSvg: visualApertura,
      visualAnimado: aperturaAnimada,
    ),
    if (pregunta != null)
      Tarjeta(orden: 2, tipo: TipoTarjeta.pregunta, texto: pregunta),
    const Tarjeta(
      orden: 2,
      texto:
          '### Ana Miga\n## Una farola no hace verano\n\nUna noche en vela '
          'tampoco hace una vida triste.\n\nPero **las bombillas también se '
          'cansan**, y eso se nota.',
    ),
    Tarjeta(
      orden: 3,
      texto:
          '### Bruno Harina\n## Pídele poco a la luz\nCuanto menos alumbra, '
          'menos se cansa. **Una vela** la tienes cerca.',
      visualSvg: visualSvg,
      visualAnimado: visualAnimado,
    ),
    const Tarjeta(
      orden: 4,
      tipo: TipoTarjeta.ultima,
      texto:
          'Cuanto menos dependa tu noche de la farola, menos te quita el '
          'sueño.\n\n**Cómo aplicarlo hoy:** apaga una luz que no uses.',
    ),
    const Tarjeta(
      orden: 5,
      tipo: TipoTarjeta.noriCierre,
      texto: 'Y ahora, a dormir. Yo primero.',
    ),
  ],
);

/// `animacionPrueba` contada en tres pasos de 15, 15 y 10 fotogramas, con dos
/// tramos más (`uno` y `dos`, de 10) para los juegos. Mide 100 × 100.
String animacionPorPasos({Map<String, Object?>? juego, int pasos = 3}) {
  final m = jsonDecode(animacionPrueba) as Map<String, Object?>;
  m['markers'] = [
    for (final (cm, tm, dr) in [
      ('paso-1', 0, 15),
      ('paso-2', 15, 15),
      ('paso-3', 50, 10),
    ].take(pasos))
      {'cm': cm, 'tm': tm, 'dr': dr},
    {'cm': 'uno', 'tm': 30, 'dr': 10},
    {'cm': 'dos', 'tm': 40, 'dr': 10},
  ];
  if (juego != null) m['juego'] = juego;
  return jsonEncode(m);
}

/// En el segundo paso, dos botones abajo: `uno` a la izquierda y `dos` a la
/// derecha.
const juegoZonas = <String, Object?>{
  'paso': 2,
  'dice': 'Toca una farola.',
  'luego': 'Prueba la otra, o sigue.',
  'zonas': [
    {'x0': 0, 'y0': 70, 'x1': 50, 'y1': 100, 'tramo': 'uno', 'nombre': 'Una'},
    {'x0': 50, 'y0': 70, 'x1': 100, 'y1': 100, 'tramo': 'dos', 'nombre': 'Dos'},
  ],
};

/// En el primer paso, un arrastre de lado a lado por la mitad de abajo.
const juegoDedo = <String, Object?>{
  'paso': 1,
  'dice': 'Lleva la luz con el dedo.',
  'luego': 'Muévela si quieres. O sigue.',
  'dedo': {
    'tramo': 'uno',
    'x0': 10,
    'x1': 90,
    'y0': 50,
    'y': 80,
    'en': 0,
    'va': 0.5,
  },
};

/// Una píldora con una tarjeta por pasos entre dos de las de siempre.
PildoraCompleta pildoraPorPasos({
  Map<String, Object?>? juego,
  int parrafos = 3,
  int pasos = 3,
}) {
  final p = pildoraPrueba();
  return PildoraCompleta(
    resumen: p.resumen,
    tarjetas: [
      p.tarjetas.first,
      Tarjeta(
        orden: 2,
        texto:
            '## Tres farolas\n\n${['Se enciende la primera.', 'Se enciende **la segunda**.', 'Y se apagan las tres.'].take(parrafos).join('\n\n')}',
        visualSvg: svgPrueba,
        visualAnimado: animacionPorPasos(juego: juego, pasos: pasos),
      ),
      ...p.tarjetas.skip(1),
    ],
  );
}
