import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../services/arranque.dart';
import '../services/servicios_conocimiento.dart';
import '../widgets/ajuste_aviso.dart';
import 'como_funciona_screen.dart';
import 'ramas_screen.dart';

/// Perfil: el cuerpo de la pestaña (el shell pone el fondo y la barra). La
/// puerta a lo que no es leer: Nori, la tienda, los logros, las ramas, el
/// aviso, la cuenta y «Cómo funciona».
class PerfilConocimientoScreen extends StatefulWidget {
  const PerfilConocimientoScreen({
    super.key,
    required this.activa,
    required this.usuarioId,
  });

  /// Si es la pestaña que se ve.
  final bool activa;
  final int usuarioId;

  @override
  State<PerfilConocimientoScreen> createState() =>
      _PerfilConocimientoScreenState();
}

class _PerfilConocimientoScreenState extends State<PerfilConocimientoScreen> {
  ServiciosConocimiento? _servicios;
  bool _invitado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    final s = _servicios = AmbitoConocimiento.de(context);
    s.cuentaGuardada.addListener(_mirarInvitado);
    _mirarInvitado();
  }

  @override
  void didUpdateWidget(PerfilConocimientoScreen anterior) {
    super.didUpdateWidget(anterior);
    if (widget.activa && !anterior.activa) _mirarInvitado();
  }

  @override
  void dispose() {
    _servicios?.cuentaGuardada.removeListener(_mirarInvitado);
    super.dispose();
  }

  Future<void> _mirarInvitado() async {
    final invitado = await ApiServiceCore.esInvitado();
    if (!mounted || invitado == _invitado) return;
    setState(() => _invitado = invitado);
  }

  Future<void> _abrir(Widget pantalla) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => pantalla));

  /// Cierra lo que haya encima del shell y abre el cuarto de Nori.
  void _irANori() {
    final propia = ModalRoute.of(context);
    Navigator.of(context).popUntil((r) => r == propia || r.isFirst);
    unawaited(_abrirNori());
  }

  Future<void> _abrirNori() {
    final t = AppLocalizations.of(context)!;
    return _abrir(
      MascotaScreen(
        usuarioId: widget.usuarioId,
        disenoZona: true,
        ayudaAnimo: AyudaCampo(
          texto: t.mascotaAyudaAnimo,
          etiquetaSemantica: t.mascotaAyudaAnimoEtiqueta,
          superindice: true,
        ),
        ayudaXp: AyudaCampo(
          texto: t.mascotaAyudaXp,
          etiquetaSemantica: t.mascotaAyudaXpEtiqueta,
          superindice: true,
        ),
      ),
    );
  }

  Future<void> _guardarNori() async {
    // Los servicios antes del `await`: al juntarse con otra cuenta el core
    // quita esta pantalla, y el aviso es el que pasa las lecturas pendientes.
    final s = AmbitoConocimiento.de(context);
    final r = await GuardaANori.mostrar(
      context,
      origen: 'perfil',
      destinoTrasLogin: destinoTrasLogin,
    );
    if (r == ResultadoGuardaANori.guardada) s.avisarCuentaGuardada();
  }

  Future<void> _abrirCuenta() async {
    final s = AmbitoConocimiento.de(context);
    final eraInvitado = _invitado;
    await _abrir(
      PerfilScreen(
        usuarioId: widget.usuarioId,
        destinoTrasLogin: destinoTrasLogin,
        mostrarAvisosApp: true,
        alCerrarSesion: () => unawaited(cerrarSesion(context)),
      ),
    );
    // También se puede guardar la cuenta desde allí.
    final sigueInvitado = await ApiServiceCore.esInvitado();
    if (eraInvitado && !sigueInvitado) s.avisarCuentaGuardada();
    if (mounted && sigueInvitado != _invitado) {
      setState(() => _invitado = sigueInvitado);
    }
  }

  Widget _grupo(String titulo, List<Widget> filas) {
    final tema = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.xs,
            top: AppSpacing.md,
            bottom: AppSpacing.xs,
          ),
          child: Semantics(
            header: true,
            child: Text(
              titulo,
              style: tema.labelMedium?.copyWith(
                color: tokens(context).textMuted,
              ),
            ),
          ),
        ),
        SuperficieIdentidad(child: Column(children: filas)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final core = NordayCoreLocalizations.of(context)!;
    final id = widget.usuarioId;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        InkWell(
          key: const ValueKey('perfil_nori'),
          onTap: () => unawaited(_abrirNori()),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              children: [
                const AvatarUsuario(radius: 40),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  t.perfilNori,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ),
        if (_invitado) ...[
          const SizedBox(height: AppSpacing.sm),
          SuperficieIdentidad(
            protagonista: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.perfilInvitado,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  key: const ValueKey('perfil_guardar_nori'),
                  onPressed: () => unawaited(_guardarNori()),
                  child: Text(t.perfilGuardarNori),
                ),
              ],
            ),
          ),
        ],
        _grupo(t.perfilGrupoNori, [
          FilaCuenta(
            key: const ValueKey('perfil_tienda'),
            icono: LucideIcons.store,
            etiqueta: core.tiendaTitulo,
            valor: '',
            alTocar: () => unawaited(
              _abrir(
                TiendaScreen(
                  usuarioId: id,
                  escaparate: true,
                  alIrANori: _irANori,
                ),
              ),
            ),
          ),
          FilaCuenta(
            key: const ValueKey('perfil_apariencia'),
            icono: LucideIcons.palette,
            etiqueta: core.aparienciaTitulo,
            valor: '',
            alTocar: () => unawaited(
              _abrir(AparienciaScreen(usuarioId: id, alIrANori: _irANori)),
            ),
          ),
          FilaCuenta(
            key: const ValueKey('perfil_logros'),
            icono: LucideIcons.medal,
            etiqueta: core.logrosTitulo,
            valor: '',
            alTocar: () => unawaited(_abrir(LogrosScreen(usuarioId: id))),
          ),
        ]),
        _grupo(t.perfilGrupoLectura, [
          FilaCuenta(
            key: const ValueKey('perfil_ramas'),
            icono: LucideIcons.shapes,
            etiqueta: t.ramasEditarTitulo,
            valor: '',
            alTocar: () => unawaited(_abrir(const RamasScreen(editar: true))),
          ),
          const AjusteAviso(),
        ]),
        _grupo(t.perfilGrupoCuenta, [
          FilaCuenta(
            key: const ValueKey('perfil_cuenta'),
            icono: LucideIcons.userRound,
            etiqueta: core.perfilTitulo,
            valor: '',
            alTocar: () => unawaited(_abrirCuenta()),
          ),
          FilaCuenta(
            key: const ValueKey('perfil_como_funciona'),
            icono: LucideIcons.circleQuestionMark,
            etiqueta: t.perfilComoFunciona,
            valor: '',
            alTocar: () => unawaited(_abrir(const ComoFuncionaScreen())),
          ),
        ]),
      ],
    );
  }
}
