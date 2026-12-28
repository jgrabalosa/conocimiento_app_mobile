import 'package:flutter/widgets.dart';

/// Una píldora dibujada con código en vez de con un Lottie. Hay una escena por
/// píldora, y se cuenta tarjeta a tarjeta y paso a paso (las dos, desde 0): lo que
/// se hace en una tarjeta puede salir en otra. Mide 360 × 256 y es de noche.
///
/// Esta clase está igual en dos sitios: en el paquete de los dibujos (privado) y en
/// el hueco que lo sustituye en el repositorio de la app (`paquetes/dibujos_vacio`).
abstract interface class DibujoPropio implements Listenable {
  /// Cuenta [paso] de [tarjeta]; con [entero], lo enseña ya acabado.
  void pon(int tarjeta, int paso, bool entero);

  /// Cuántos segundos tarda en contarse.
  double dura(int tarjeta, int paso);

  /// Pasa el tiempo. Al terminar, avisa a quien escuche.
  void avanza(double segundos);

  /// Lo que hay ahora, centrado en [lado].
  void pinta(Canvas lienzo, Size lado);

  /// Qué puede hacer ahora quien lee. Vacía, nada: un toque sigue.
  String pista();

  /// El dedo, en las medidas del dibujo: baja (y dice si se lo queda), se mueve y
  /// sube.
  bool baja(double x, double y);
  void mueve(double x, double y);
  void sube(double x, double y);

  /// Al acabar este paso se sigue solo, sin esperar un toque.
  bool pasaSolo(int tarjeta, int paso);

  /// «Reducir movimiento».
  set quieto(bool valor);

  void dispose();
}
