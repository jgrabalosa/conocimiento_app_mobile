import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../main.dart';
import '../theme/conocimiento_theme.dart';
import '../widgets/bucle_pildoras.dart';
import 'biblioteca_screen.dart';
import 'perfil_usuario_lector_screen.dart';

/// La pantalla principal: el bucle de píldoras y nada más.
///
/// Sin pestañas ni `NavigationBar`, y por tanto sin `PageView`. Colección y
/// Perfil no son actividades paralelas al bucle —no hay nada paralelo al
/// bucle—, así que se abren con `Navigator.push` desde el `AppBar`, igual que
/// hace `HomeShell` en Hábitos con Colección y Logros.
class HomeConocimientoScreen extends StatelessWidget {
  const HomeConocimientoScreen({super.key});

  void _abrir(BuildContext context, Widget pantalla) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
  }

  /// Está aquí para poder probar con varias cuentas sin desinstalar la app.
  /// Va en el menú y no como icono suelto para que no se pulse sin querer.
  Future<void> _cerrarSesion(BuildContext context) async {
    await ApiServiceCore.logout();
    if (!context.mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(destinoTrasLogin: destinoTrasLogin),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _CabeceraPortada(
              onBiblioteca: () => _abrir(context, const BibliotecaScreen()),
              onPerfil: () =>
                  _abrir(context, const PerfilUsuarioLectorScreen()),
              onCerrarSesion: () => _cerrarSesion(context),
            ),
            const Expanded(child: BuclePildoras()),
          ],
        ),
      ),
    );
  }
}

class _CabeceraPortada extends StatelessWidget {
  final VoidCallback onBiblioteca;
  final VoidCallback onPerfil;
  final VoidCallback onCerrarSesion;

  const _CabeceraPortada({
    required this.onBiblioteca,
    required this.onPerfil,
    required this.onCerrarSesion,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: Container(
        decoration: marcoEditorial(sombra: false),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    'NORDAY · CONOCIMIENTO',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.ibmPlexSans(
                      color: ConocimientoColors.tintaSuave,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
                _IconoCabecera(
                  tooltip: 'Biblioteca',
                  icon: LucideIcons.library,
                  onPressed: onBiblioteca,
                ),
                _IconoCabecera(
                  tooltip: 'Perfil',
                  icon: LucideIcons.userRound,
                  onPressed: onPerfil,
                ),
                PopupMenuButton<String>(
                  tooltip: 'Menú',
                  icon: const Icon(
                    LucideIcons.menu,
                    color: ConocimientoColors.azul,
                  ),
                  onSelected: (valor) {
                    if (valor == 'logout') onCerrarSesion();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'logout',
                      child: Row(
                        children: [
                          Icon(LucideIcons.logOut, size: 20),
                          SizedBox(width: 12),
                          Text('Cerrar sesión'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Conocimiento',
              style: GoogleFonts.fraunces(
                color: ConocimientoColors.azulProfundo,
                fontSize: 36,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                const Expanded(
                  child: Divider(
                    color: ConocimientoColors.azul,
                    thickness: 1,
                    height: 1,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'CUADERNO DE IDEAS',
                  style: GoogleFonts.ibmPlexSans(
                    color: ConocimientoColors.tintaSuave,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.6,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _IconoCabecera extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  const _IconoCabecera({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, color: ConocimientoColors.azul, size: 20),
      onPressed: onPressed,
    );
  }
}
