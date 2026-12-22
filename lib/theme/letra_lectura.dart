import 'package:flutter/material.dart';

/// El único sitio con tamaños de lectura. Todo en Literata (regular, cursiva y
/// negrita de verdad, en el `pubspec.yaml`), sin tracking. Crece con la letra
/// del sistema, como todo lo demás.
///
/// Un tamaño nuevo (T-356, el botón «Aa») es otro [factor].
@immutable
class LetraLectura {
  const LetraLectura(this.color, {this.factor = 1});

  final Color color;

  /// Cuánto se agranda respecto a lo de serie (hoy 1).
  final double factor;

  static const String familia = 'Literata';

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
