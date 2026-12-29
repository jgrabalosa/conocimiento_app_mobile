import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'papel.dart';

/// El único sitio con tamaños de lectura. Todo en Literata (regular, cursiva y
/// negrita de verdad, en el `pubspec.yaml`), sin tracking. Crece con la letra
/// del sistema, como todo lo demás, y con el botón «Aa» ([factor]).
@immutable
class LetraLectura {
  const LetraLectura(this.color, {this.factor = 1});

  /// Con el factor del papel que hay por encima (`AjustesLectura.factor`).
  factory LetraLectura.en(BuildContext context, Color color) =>
      LetraLectura(color, factor: EnPapel.factorDe(context));

  final Color color;

  /// Cuánto se agranda respecto a lo de serie: `cuerpo / 20`.
  final double factor;

  /// Un titular (el de la tarjeta, el enunciado del reto): el de [base], o 1,2
  /// veces el cuerpo si es mayor, para que no se quede por debajo del texto al
  /// agrandar la letra. De serie y más pequeña, no cambia.
  TextStyle? titular(TextStyle? base) {
    if (base == null || factor <= 1) return base;
    final minimo = cuerpo.fontSize! * 1.2;
    return base.copyWith(fontSize: math.max(base.fontSize ?? 0, minimo));
  }

  static const String familia = 'Literata';

  /// Lo ancho que es, como mucho, un texto que se lee.
  static const double anchoColumna = 460;

  TextStyle _estilo(
    double tamano,
    double interlineado, {
    FontWeight peso = FontWeight.w400,
  }) => TextStyle(
    fontFamily: familia,
    fontSize: tamano * factor,
    height: interlineado,
    fontWeight: peso,
    fontStyle: FontStyle.normal,
    letterSpacing: 0,
    color: color,
  );

  /// El texto de la píldora.
  TextStyle get cuerpo => _estilo(20, 1.5);

  /// Lo que Nori dice y las opciones de un reto.
  TextStyle get mediana => _estilo(18, 1.4);

  /// Una nota.
  TextStyle get nota => _estilo(15, 1.4);

  /// La etiqueta que encabeza una tarjeta.
  TextStyle get antetitulo => _estilo(15, 1.3, peso: FontWeight.w700);
}

/// Lo más que crece un titular grande con la letra del móvil: al doble partiría
/// las palabras por la mitad. Lo demás sí crece al doble.
const double letraMaximaTitular = 1.35;

TextScaler escalaTitular(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: letraMaximaTitular);
