import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/pestana.dart';
import '../services/arranque.dart';
import '../services/servicios_conocimiento.dart';
import 'aviso_screen.dart';
import 'como_funciona_screen.dart';
import 'ramas_screen.dart';

/// Abre el Menú encima de la barra: lo que no es leer ni Nori. Antes de
/// abrirlo se relee si es invitado (pudo guardar la cuenta en otra pantalla).
Future<void> abrirMenuConocimiento(
  BuildContext context, {
  required int usuarioId,
  required double alturaBarra,
}) async {
  final invitado = await ApiServiceCore.esInvitado();
  if (!context.mounted) return;
  await PanelMenuNorday.mostrar(
    context,
    alturaBarra: alturaBarra,
    grupos: gruposMenuConocimiento(
      context,
      usuarioId: usuarioId,
      invitado: invitado,
    ),
  );
}

/// Los grupos del Menú, por orden.
List<List<EntradaMenuNorday>> gruposMenuConocimiento(
  BuildContext context, {
  required int usuarioId,
  required bool invitado,
}) {
  final t = AppLocalizations.of(context)!;
  final core = NordayCoreLocalizations.of(context)!;

  Future<void> abrir(Widget pantalla) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => pantalla));

  // Cierra lo que haya encima del shell y va a la pestaña de Nori.
  void irANori() {
    final servicios = AmbitoConocimiento.de(context);
    servicios.pedirPestana(PestanaConocimiento.nori);
  }

  Future<void> guardarNori() async {
    // Los servicios antes del `await`: al juntarse con otra cuenta el core
    // quita esta pantalla, y el aviso es el que pasa las lecturas pendientes.
    final s = AmbitoConocimiento.de(context);
    final r = await GuardaANori.mostrar(
      context,
      // El origen sigue siendo 'perfil': cambiarlo rompería la serie de datos.
      origen: 'perfil',
      destinoTrasLogin: destinoTrasLogin,
    );
    if (r == ResultadoGuardaANori.guardada) s.avisarCuentaGuardada();
  }

  Future<void> abrirCuenta() async {
    final s = AmbitoConocimiento.de(context);
    await abrir(
      PerfilScreen(
        usuarioId: usuarioId,
        destinoTrasLogin: destinoTrasLogin,
        alCerrarSesion: () => unawaited(cerrarSesion(context)),
      ),
    );
    // También se puede guardar la cuenta desde allí.
    final sigueInvitado = await ApiServiceCore.esInvitado();
    if (invitado && !sigueInvitado) s.avisarCuentaGuardada();
  }

  return [
    [
      if (invitado)
        EntradaMenuNorday(
          icono: LucideIcons.cloudUpload,
          texto: t.menuGuardarNori,
          destacada: true,
          alPulsar: () => unawaited(guardarNori()),
        ),
    ],
    [
      EntradaMenuNorday(
        icono: LucideIcons.palette,
        texto: core.aparienciaTitulo,
        alPulsar: () => unawaited(
          abrir(AparienciaScreen(usuarioId: usuarioId, alIrANori: irANori)),
        ),
      ),
      EntradaMenuNorday(
        icono: LucideIcons.store,
        texto: core.tiendaTitulo,
        alPulsar: () => unawaited(
          abrir(
            TiendaScreen(
              usuarioId: usuarioId,
              escaparate: true,
              alIrANori: irANori,
            ),
          ),
        ),
      ),
      EntradaMenuNorday(
        icono: LucideIcons.medal,
        texto: core.logrosTitulo,
        alPulsar: () => unawaited(abrir(LogrosScreen(usuarioId: usuarioId))),
      ),
    ],
    [
      EntradaMenuNorday(
        icono: LucideIcons.shapes,
        texto: t.ramasEditarTitulo,
        alPulsar: () => unawaited(abrir(const RamasScreen())),
      ),
      EntradaMenuNorday(
        icono: LucideIcons.bell,
        texto: t.menuAviso,
        alPulsar: () => unawaited(abrir(const AvisoScreen())),
      ),
    ],
    [
      EntradaMenuNorday(
        icono: LucideIcons.userRound,
        texto: core.perfilTitulo,
        alPulsar: () => unawaited(abrirCuenta()),
      ),
      EntradaMenuNorday(
        icono: LucideIcons.circleQuestionMark,
        texto: t.menuComoFunciona,
        alPulsar: () => unawaited(abrir(const ComoFuncionaScreen())),
      ),
    ],
  ];
}
