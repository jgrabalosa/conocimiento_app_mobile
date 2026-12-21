import 'package:conocimiento_app_mobile/models/categoria_conocimiento.dart';
import 'package:conocimiento_app_mobile/models/hoy.dart';
import 'package:conocimiento_app_mobile/models/pildora.dart';
import 'package:conocimiento_app_mobile/models/reto.dart';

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
  EstadoPildora estado = EstadoPildora.nueva,
  bool guardada = false,
  int nivel = 1,
}) => PildoraResumen(
  id: id,
  titulo: titulo ?? 'Por qué bostezan las farolas',
  gancho: 'Una pregunta absurda con una respuesta que no lo es.',
  nivel: nivel,
  minutos: 2,
  rama: ramaPrueba,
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

PildoraCompleta pildoraPrueba({
  int id = 3,
  bool leida = false,
  Reto? retoInmediato,
  EstadoPildora estado = EstadoPildora.nueva,
  bool guardada = false,
  String? visualSvg,
}) => PildoraCompleta(
  resumen: resumenPrueba(id: id, estado: estado, guardada: guardada),
  tipo: 'CONCEPTO',
  tarjetas: [
    const Tarjeta(
      orden: 1,
      tipo: TipoTarjeta.noriApertura,
      texto: 'Hoy toca algo curioso sobre farolas.',
    ),
    const Tarjeta(
      orden: 2,
      texto: 'Las farolas viven de noche y de paciencia.',
    ),
    Tarjeta(
      orden: 3,
      texto: 'Su luz depende de un sensor que mide la penumbra.',
      visualSvg: visualSvg,
    ),
    const Tarjeta(
      orden: 4,
      tipo: TipoTarjeta.ultima,
      texto: 'Quien mide la penumbra decide cuándo se enciende todo.',
    ),
    const Tarjeta(
      orden: 5,
      tipo: TipoTarjeta.noriCierre,
      texto: 'Mañana mira una farola con otros ojos.',
    ),
  ],
  fuentes: const [
    Fuente(
      titulo: 'Manual inventado de alumbrado',
      autor: 'Ana Ejemplo',
      anio: 1990,
      tipo: 'LIBRO',
    ),
  ],
  autores: const ['Ana Ejemplo', 'Luis Muestra'],
  leida: leida,
  retoInmediato: retoInmediato,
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
}) => Hoy(
  siguiente: siguiente,
  motivo: motivo,
  bandeja: BandejaResumen(pendientes: pendientes),
);
