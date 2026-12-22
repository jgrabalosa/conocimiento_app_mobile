import 'package:conocimiento_app_mobile/models/categoria_conocimiento.dart';
import 'package:conocimiento_app_mobile/models/hoy.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/reto.dart';
import 'package:conocimiento_app_mobile/models/ruta.dart';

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
}) => PildoraResumen(
  id: id,
  titulo: titulo ?? 'Por qué bostezan las farolas',
  gancho: gancho ?? 'Una pregunta absurda con una respuesta que no lo es.',
  nivel: nivel,
  minutos: 2,
  rama: ramaPrueba,
  ruta: rutaRefPrueba,
  estado: estado,
  guardada: guardada,
);

RutaResumen rutaPrueba({
  int id = 3,
  int ramaId = 1,
  int hechas = 2,
  int total = 6,
}) => RutaResumen(
  id: id,
  codigo: 'ruta-$id',
  titulo: 'Ruta $id de andar por casa',
  descripcion: 'Un recorrido corto por lo cotidiano.',
  ramaId: ramaId,
  hechas: hechas,
  total: total,
);

/// Nivel 1 abierto (una hecha, una sin reto, una nueva) y nivel 2 cerrado,
/// con una bloqueada y una ya hecha.
RutaDetalle rutaDetallePrueba() => RutaDetalle(
  ruta: rutaPrueba(),
  niveles: [
    NivelRuta(
      nivel: 1,
      abierto: true,
      hechas: 2,
      total: 3,
      pildoras: [
        resumenPrueba(id: 11, titulo: 'Primera', estado: EstadoPildora.hecha),
        resumenPrueba(
          id: 12,
          titulo: 'Segunda',
          estado: EstadoPildora.faltaReto,
        ),
        resumenPrueba(id: 13, titulo: 'Tercera'),
      ],
    ),
    NivelRuta(
      nivel: 2,
      abierto: false,
      faltan: 1,
      hechas: 1,
      total: 2,
      pildoras: [
        resumenPrueba(
          id: 21,
          titulo: 'Cuarta',
          nivel: 2,
          estado: EstadoPildora.bloqueada,
        ),
        resumenPrueba(
          id: 22,
          titulo: 'Quinta',
          nivel: 2,
          estado: EstadoPildora.hecha,
        ),
      ],
    ),
  ],
);

/// Tres opciones; la correcta es la 1.
Reto retoPrueba({int id = 9}) => Reto(
  id: id,
  enunciado: '¿Qué hace una farola cuando nadie la mira?',
  opciones: const ['Bosteza', 'Alumbra', 'Se apaga sola'],
);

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

final categoriasPrueba = [
  CategoriaConocimiento(
    categoriaId: 1,
    codigo: 'mente',
    nombre: 'Mente',
    descripcion: 'Cómo pensamos y por qué.',
  ),
  CategoriaConocimiento(
    categoriaId: 2,
    codigo: 'filosofia',
    nombre: 'Filosofía',
    descripcion: 'Preguntas que no caducan.',
  ),
  CategoriaConocimiento(
    categoriaId: 3,
    codigo: 'productividad',
    nombre: 'Productividad',
    descripcion: 'Hacer más con menos ruido.',
  ),
];

Hoy hoyPrueba({
  PildoraResumen? siguiente,
  MotivoHoy? motivo,
  int pendientes = 0,
  int faltan = 0,
  String? portadaSvg,
  int dias = 0,
  bool hoyCuenta = false,
  int protectores = 0,
  bool protegidaAyer = false,
  RutaEnCurso? rutaEnCurso,
  int hechasHoy = 0,
  PrimerReto? primero,
}) => Hoy(
  siguiente: siguiente,
  portadaSvg: portadaSvg,
  motivo: motivo,
  bandeja: BandejaResumen(
    pendientes: pendientes,
    faltan: faltan,
    primero: primero,
  ),
  racha: Racha(
    dias: dias,
    hoyCuenta: hoyCuenta,
    protectores: protectores,
    protegidaAyer: protegidaAyer,
  ),
  rutaEnCurso: rutaEnCurso,
  hechasHoy: hechasHoy,
);
