import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:norday_conocimiento_dibujos/norday_conocimiento_dibujos.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/aviso.dart';
import '../models/lectura.dart';
import '../models/pildora.dart';
import '../models/pregunta.dart';
import '../models/pestana.dart';
import '../models/premio.dart';
import '../models/reto.dart';
import '../models/texto_tarjeta.dart';
import '../services/ajustes_lectura.dart';
import '../services/analytics_conocimiento.dart';
import '../services/api_conocimiento.dart';
import '../services/entrada.dart';
import '../services/logros_por_celebrar.dart';
import '../services/servicios_conocimiento.dart';
import '../theme/barras_sistema.dart';
import '../theme/color_rama.dart';
import '../theme/papel.dart';
import '../widgets/barra_escuchar.dart';
import '../widgets/barra_segmentos.dart';
import '../widgets/con_mas.dart';
import 'bandeja_screen.dart';
import 'ir_a_logro.dart';
import '../widgets/error_carga.dart';
import '../widgets/fin_pildora.dart';
import '../widgets/hoja_fuentes.dart';
import '../widgets/hoja_lectura.dart';
import '../widgets/nori_dice.dart';
import '../widgets/escena_propia.dart';
import '../widgets/pagina_por_pasos.dart';
import '../widgets/paginas_pildora.dart';
import '../widgets/tarjeta_avisos.dart';
import '../widgets/tarjeta_pregunta.dart';
import '../widgets/tarjeta_reto.dart';
import '../widgets/vista_freno.dart';

/// Abre una píldora por encima de todo, por su portada. Acaba al cerrarse; si se
/// ha leído, antes avisa a [alLeerla].
Future<void> abrirPildora(
  BuildContext context,
  int pildoraId, {
  VoidCallback? alLeerla,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => PildoraScreen(pildoraId: pildoraId, alLeerla: alLeerla),
  ),
);

enum _Fase { cargando, error, leyendo, enviando, falloEnvio, reto, fin }

/// Cómo se ha llegado al fin: sin reto, con él contestado, dejándolo o con la
/// lectura guardada en el móvil porque no ha llegado al servidor.
enum _Final { leida, hecha, pegada, guardada }

/// Una píldora: la portada, sus tarjetas de lado y, al terminar, lo ganado.
class PildoraScreen extends StatefulWidget {
  const PildoraScreen({
    super.key,
    required this.pildoraId,
    this.alLeerla,
    this.dibujos = dibujosPropios,
  });

  final int pildoraId;

  /// Se ha terminado de leer, haya llegado o no al servidor.
  final VoidCallback? alLeerla;

  /// Los que esta versión lleva hechos con código, por su nombre.
  final Map<String, DibujoPropio Function()> dibujos;

  @override
  State<PildoraScreen> createState() => _PildoraScreenState();
}

class _PildoraScreenState extends State<PildoraScreen> {
  final PageController _paginas = PageController();
  ServiciosConocimiento? _servicios;

  /// Los logros de lectura y reto, juntos hasta el final.
  late final LogrosPorCelebrar _logros;
  _Fase _fase = _Fase.cargando;
  Object? _error;
  PildoraCompleta? _pildora;

  /// Las que se pasan después de la portada. Una de un tipo que esta versión
  /// no conoce se salta: el servidor puede ir por delante.
  List<Tarjeta> _tarjetas = const [];
  int _pagina = 0;

  /// Ya pasó de la portada alguna vez.
  bool _empezada = false;
  bool _guardando = false;

  /// La lectura de esta vez: se crea una vez y los reintentos mandan la misma.
  PeticionLectura? _peticion;

  /// Lo de la lectura más lo del reto.
  Premio _premio = const Premio();
  List<int> _diasRetos = const [];
  Reto? _reto;
  _Final _final = _Final.leida;
  bool _saliendo = false;

  /// Lo que contestó el servidor a la lectura de esta vez; `null` si no la hay o
  /// no ha llegado.
  ResultadoLectura? _apuntada;

  // La tarjeta de los avisos, tras la primera píldora leída.
  bool _decidiendoFin = false;
  bool _tarjetaAvisos = false;
  bool _pidiendoAvisos = false;

  /// Concedido: el fin dice «Apuntado» con la hora.
  bool _apuntado = false;
  AvisoDiario? _aviso;
  Future<bool>? _tocaAvisos;

  /// La barra de «Escuchar» está puesta.
  bool _audioAbierto = false;

  // «¿Tú qué crees?»: ni se guardan ni se envían; viven y mueren con la
  // pantalla.
  PreguntaPildora? _pregunta;
  int? _elegida;
  bool? _sigue;

  // Las tarjetas que se cuentan toque a toque.
  /// Por página; `null` si es de las de siempre. Abrir su animación cuesta: una
  /// vez, y la siguiente se prepara mientras se lee esta.
  final Map<int, TarjetaPorPasos?> _porPasos = {};
  Timer? _preparar;

  /// Los que lleva hechos con código, si lleva alguno.
  late final DibujosDePildora _dibujos = DibujosDePildora(widget.dibujos);

  /// En qué paso está cada página; sin apuntar, en el primero.
  final Map<int, int> _pasos = {};

  /// Se ha vuelto atrás: lo que se ve ya se contó, y sale acabado.
  bool _yaVista = false;

  int get _total => _tarjetas.length + 1;

  TarjetaPorPasos? _pasosDe(int pagina) =>
      pagina < 1 || pagina > _tarjetas.length
      ? null
      : _porPasos.putIfAbsent(
          pagina,
          () => TarjetaPorPasos.de(_tarjetas[pagina - 1], _dibujos),
        );

  int _pasoDe(int pagina) => _pasos[pagina] ?? 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_servicios != null) return;
    _servicios = AmbitoConocimiento.de(context);
    _servicios!.lectura.addListener(_alCambiarLectura);
    _logros = LogrosPorCelebrar(_servicios!.celebrar);
    unawaited(_cargar());
  }

  @override
  void dispose() {
    final p = _pildora;
    // Cerrada a medio leer. Releer una ya leída no es abandonarla.
    if (_fase == _Fase.leyendo && p != null && !p.leida) {
      unawaited(
        AnalyticsConocimiento.pildoraAbandonada(
          widget.pildoraId,
          pagina: _pagina + 1,
          total: _total,
        ),
      );
    }
    _servicios?.lectura.removeListener(_alCambiarLectura);
    _preparar?.cancel();
    _paso?.cancel();
    _logros.cerrar();
    _paginas.dispose();
    super.dispose();
    // Al final: la escena que se cierra aún lo suelta.
    _dibujos.cerrar();
  }

  Future<void> _cargar() async {
    if (_fase != _Fase.cargando) setState(() => _fase = _Fase.cargando);
    try {
      final p = await _servicios!.copias.pildora(widget.pildoraId);
      if (!mounted) return;
      setState(() {
        _pildora = p;
        _pregunta = null;
        _elegida = null;
        _sigue = null;
        final tarjetas = <Tarjeta>[];
        for (final t in p.tarjetas) {
          if (t.tipo == TipoTarjeta.pregunta) {
            // Solo la primera que se entienda; las demás se saltan.
            if (_pregunta != null) continue;
            final leida = PreguntaPildora.de(t.texto);
            if (leida == null) continue;
            _pregunta = leida;
            tarjetas.add(t);
          } else if (t.tipo != TipoTarjeta.noriApertura &&
              t.tipo != TipoTarjeta.desconocida) {
            tarjetas.add(t);
          }
        }
        _tarjetas = tarjetas;
        _porPasos.clear();
        _pasos.clear();
        // Leída y sin contestar: el reto la estaba esperando.
        _reto = p.leida ? p.retoInmediato : null;
        _fase = _reto == null ? _Fase.leyendo : _Fase.reto;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _fase = _Fase.error;
      });
      if (e case ErrorConocimiento(motivo: MotivoError.bandejaLlena)) {
        unawaited(AnalyticsConocimiento.frenoVisto(e.faltan ?? 0));
      }
    }
  }

  /// Con la última tarjeta contada, cerrar es haberla leído: lo mismo que
  /// «Terminar».
  void _cerrar() {
    final leidaEntera =
        _fase == _Fase.leyendo &&
        _tarjetas.isNotEmpty &&
        !_pildora!.leida &&
        _pagina == _total - 1 &&
        _pasoDe(_pagina) + 1 >= (_pasosDe(_pagina)?.pasos ?? 1);
    if (leidaEntera) {
      unawaited(_terminar());
    } else {
      Navigator.of(context).pop();
    }
  }

  /// Se está pasando de página: un segundo toque no se lleva también la que
  /// llega, ni termina la píldora.
  bool get _pasando => _paso?.isActive ?? false;
  Timer? _paso;

  void _irA(int pagina) {
    _paso?.cancel();
    _paso = Timer(AppMovimiento.medio, () {});
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _paginas.jumpToPage(pagina);
    } else {
      unawaited(
        _paginas.animateToPage(
          pagina,
          duration: AppMovimiento.medio,
          curve: AppMovimiento.curva,
        ),
      );
    }
  }

  void _alPasar(int pagina) {
    if (!_empezada && pagina > 0) _apuntarEmpezada();
    setState(() {
      _yaVista = pagina < _pagina;
      _pagina = pagina;
    });
  }

  /// Con la página ya quieta: las de delante vuelven a empezar y la siguiente
  /// se prepara.
  bool _alAsentar(ScrollEndNotification n) {
    if (n.depth != 0) return false;
    if (_pasos.keys.any((p) => p > _pagina)) {
      setState(() => _pasos.removeWhere((p, _) => p > _pagina));
    }
    _preparar?.cancel();
    _preparar = Timer(
      const Duration(milliseconds: 600),
      () => _pasosDe(_pagina + 1),
    );
    return false;
  }

  /// Un toque: el paso siguiente o, si no quedan, la página siguiente.
  void _seguir() {
    if (_fase != _Fase.leyendo || _pasando) return;
    final paso = _pasoDe(_pagina);
    if (paso + 1 < (_pasosDe(_pagina)?.pasos ?? 0)) {
      setState(() {
        _pasos[_pagina] = paso + 1;
        _yaVista = false;
      });
    } else if (_pagina < _total - 1) {
      _irA(_pagina + 1);
    }
  }

  /// Al revés, y sin volver a contar nada: el paso de antes, ya acabado.
  void _volver() {
    final paso = _pasoDe(_pagina);
    if (paso > 0) {
      setState(() {
        _pasos[_pagina] = paso - 1;
        _yaVista = true;
      });
    } else {
      _irA(_pagina - 1);
    }
  }

  void _apuntarEmpezada() {
    _empezada = true;
    unawaited(AnalyticsConocimiento.pildoraEmpezada(widget.pildoraId));
  }

  /// Escucharla hasta el final es leerla: lo mismo que «Terminar». Si ya no se
  /// está leyendo (ya se pulsó), no se manda otra.
  void _alTerminarAudio() {
    if (_fase != _Fase.leyendo) return;
    unawaited(_terminar());
  }

  void _pulsarTerminar() {
    if (!_pasando) unawaited(_terminar());
  }

  Future<void> _terminar() async {
    // Ni a la vez ni dos veces: solo leyendo o tras un fallo.
    if (_fase != _Fase.leyendo && _fase != _Fase.falloEnvio) return;
    if (_peticion == null && _pregunta != null) {
      unawaited(
        AnalyticsConocimiento.preguntaPrevia(
          widget.pildoraId,
          contestada: _elegida != null,
        ),
      );
    }
    final s = _servicios!;
    final peticion = _peticion ??= PeticionLectura(
      clave: s.nuevaClave(),
      pildoraId: widget.pildoraId,
      leidaUtc: s.ahora().toUtc(),
    );
    setState(() => _fase = _Fase.enviando);
    final resultado = await _enviar(peticion);
    if (resultado is! LecturaFallida) widget.alLeerla?.call();
    // Mañana, «¿Te acuerdas de esta idea?». Releer una no cuenta.
    if (resultado is LecturaAceptada? && !_pildora!.leida) {
      unawaited(s.copias.apuntarRecuerdo(_pildora!, s.ahora()));
    }
    switch (resultado) {
      case null:
        if (mounted) _acabar(_Final.guardada);
      case LecturaAceptada(:final resultado):
        s.avisarCambio();
        solicitarRefrescoMascota();
        _logros.anotar(resultado.premio.logros);
        if (!mounted) return;
        final reto = resultado.retoInmediato ?? _pildora!.retoInmediato;
        _apuntada = resultado;
        _premio = resultado.premio;
        _diasRetos = resultado.diasRetos;
        if (reto == null) return _acabar(_Final.leida);
        setState(() {
          _reto = reto;
          _fase = _Fase.reto;
        });
      case LecturaRechazada():
        // El servidor no la tiene: tampoco admitiría el reto.
        if (mounted) _acabar(_Final.leida);
      case LecturaFallida():
        if (mounted) setState(() => _fase = _Fase.falloEnvio);
    }
  }

  /// Por la cola, que la guarda antes de enviarla. `null`: guardada está, y se
  /// enviará sola cuando se pueda. Si el móvil no pudo guardarla, directa.
  Future<ResultadoEnvioLectura?> _enviar(PeticionLectura peticion) async {
    final s = _servicios!;
    final cola = s.colaLecturas;
    final usuarioId = await s.usuarioActual();
    if (usuarioId == null ||
        !await cola.encolar(peticion, usuarioId: usuarioId)) {
      return s.api.enviarLectura(peticion);
    }
    // Guardada ya está: con mala red no se tiene a nadie mirando una rueda.
    await cola
        .procesar(forzar: true)
        .timeout(const Duration(seconds: 4), onTimeout: () {});
    final resultado = cola.resultadoDe(peticion.clave);
    return resultado is LecturaFallida ? null : resultado;
  }

  /// Lo que ha llegado al servidor, sin nada a medias: se le puede preguntar.
  bool _completa(_Final como) =>
      como == _Final.hecha || (como == _Final.leida && _apuntada != null);

  /// Con la píldora completa, antes se decide, en tres décimas como mucho, si
  /// el fin lleva la tarjeta de los avisos.
  void _acabar(_Final como) {
    if (_completa(como)) {
      unawaited(_acabarCompleta(como));
    } else {
      _ponerFin(como);
    }
  }

  Future<void> _acabarCompleta(_Final como) async {
    if (_decidiendoFin) return;
    _decidiendoFin = true;
    _mirarAvisos();
    _tarjetaAvisos = await _tocaAvisos!.timeout(
      const Duration(milliseconds: 300),
      onTimeout: () => false,
    );
    _decidiendoFin = false;
    if (mounted) _ponerFin(como);
  }

  /// Al acabar de leer o, con reto, al llegar la corrección: si toca ofrecer los avisos (solo mira el móvil) y, aparte, a qué hora van (que es
  /// del servidor: si no ha llegado, la tarjeta sale sin ella).
  void _mirarAvisos() => _tocaAvisos ??= _decidirAvisos();

  /// `false`: no toca, o no se sabe. Nunca lanza.
  Future<bool> _decidirAvisos() async {
    try {
      final s = _servicios!;
      final usuarioId = await s.usuarioActual();
      if (usuarioId == null || !await tocanAvisos(s, usuarioId)) return false;
      unawaited(_leerAviso());
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Sin `setState`: lo ya pintado no salta.
  Future<void> _leerAviso() async {
    try {
      final aviso = await _servicios!.api.aviso();
      _aviso ??= aviso;
    } catch (_) {}
  }

  /// «Sí, avísame»: el diálogo del sistema; si lo dan, el aviso queda
  /// encendido. Con o sin permiso, ya está preguntado.
  Future<void> _aceptarAvisos() async {
    if (_pidiendoAvisos) return;
    setState(() => _pidiendoAvisos = true);
    final s = _servicios!;
    var concedido = false;
    int? usuarioId;
    try {
      usuarioId = await s.usuarioActual();
      concedido = usuarioId != null && await s.pedirAvisos(usuarioId);
      if (usuarioId != null) await apuntarAvisosPreguntado(usuarioId);
    } catch (e) {
      debugPrint('Avisos: no se pudo pedir: $e');
    }
    unawaited(
      AnalyticsConocimiento.avisosPregunta(concedido ? 'si' : 'denegado'),
    );
    var aviso = _aviso;
    if (concedido) {
      try {
        aviso ??= await s.api.aviso();
        if (!aviso.activo) {
          await s.api.guardarAviso(aviso.copia(activo: true));
          aviso = aviso.copia(activo: true);
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _pidiendoAvisos = false;
      _tarjetaAvisos = false;
      _apuntado = concedido;
      _aviso = aviso;
    });
  }

  /// «Ahora no»: el fin de siempre, y no se vuelve a preguntar.
  Future<void> _rechazarAvisos() async {
    if (_pidiendoAvisos) return;
    unawaited(AnalyticsConocimiento.avisosPregunta('no'));
    setState(() => _tarjetaAvisos = false);
    try {
      final usuarioId = await _servicios!.usuarioActual();
      if (usuarioId != null) await apuntarAvisosPreguntado(usuarioId);
    } catch (_) {}
  }

  void _ponerFin(_Final como) {
    // Sus botones salen donde estaba «Terminar»: un segundo toque no los pulsa.
    _paso?.cancel();
    _paso = Timer(const Duration(milliseconds: 600), () {});
    setState(() {
      _final = como;
      _fase = _Fase.fin;
    });
    // Con el final ya pintado debajo. Si se cierra antes, lo hace `cerrar`.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _logros.celebrar();
    });
  }

  /// Sale del fin a [pestana]. Con la píldora completa, antes van las
  /// preguntas de quien llega nuevo.
  Future<void> _salir(PestanaConocimiento pestana) async {
    if (_saliendo || _pasando) return;
    setState(() => _saliendo = true);
    if (_completa(_final)) {
      await preguntasDeEntrada(context, racha: _apuntada?.racha?.dias ?? 0);
    }
    if (!mounted) return;
    // Primero se cierra ella; el shell cierra lo que hubiera debajo.
    Navigator.of(context).pop();
    _servicios!.pedirPestana(pestana);
  }

  Future<void> _guardar() async {
    final p = _pildora;
    if (p == null || _guardando) return;
    final s = _servicios!;
    final aviso = ScaffoldMessenger.of(context);
    final fallo = AppLocalizations.of(context)!.guardadoError;
    final poner = !p.resumen.guardada;
    _guardando = true;
    try {
      await s.api.guardar(p.resumen.id, poner);
      s.avisarCambio();
      if (!mounted) return;
      setState(() => _pildora = p.conGuardada(poner));
    } catch (_) {
      if (mounted) {
        aviso.showSnackBar(
          SnackBar(
            content: Text(fallo),
            // Por encima de los botones de abajo.
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.xl * 3,
            ),
          ),
        );
      }
    } finally {
      _guardando = false;
    }
  }

  void _escuchar() {
    unawaited(AnalyticsConocimiento.escuchada(widget.pildoraId));
    setState(() => _audioAbierto = true);
  }

  void _verFuentes() => unawaited(
    HojaFuentes.mostrar(
      context,
      fuentes: _pildora!.fuentes,
      autores: _pildora!.autores,
      texto: switch (_tarjetas
          .where((t) => t.tipo == TipoTarjeta.ultima)
          .firstOrNull) {
        final ultima? => TextoFinal.leer(ultima.texto).deDonde,
        null => null,
      },
    ),
  );

  void _compartir() {
    final r = _pildora!.resumen;
    final firma = AppLocalizations.of(context)!.compartirFirma;
    unawaited(AnalyticsConocimiento.compartida(r.id));
    unawaited(_servicios!.compartir('${r.titulo}\n\n${r.gancho}\n\n$firma'));
  }

  /// Cómo se lee: lo elegido en «Aa».
  AjustesLectura get _ajustes => _servicios!.lectura.value;

  (Papel, TokensContextuales)? _papelGuardado;

  /// El papel de las tarjetas y del reto: el elegido, sobre la identidad
  /// equipada. Se calcula una vez por papel.
  TokensContextuales get _papel {
    final papel = _ajustes.papel;
    final guardado = _papelGuardado;
    if (guardado != null && guardado.$1 == papel) return guardado.$2;
    final nuevo = papelDe(papel);
    _papelGuardado = (papel, nuevo);
    return nuevo;
  }

  /// Cambia el tamaño o el papel con la hoja abierta: se repinta en el sitio,
  /// la misma tarjeta (el `PageController` es el mismo).
  void _alCambiarLectura() {
    if (mounted) setState(() {});
  }

  void _abrirLectura() => unawaited(HojaLectura.mostrar(context));

  Widget _botonLectura(Color color) => IconButton(
    key: const ValueKey('lectura_ajustes'),
    onPressed: _abrirLectura,
    color: color,
    tooltip: AppLocalizations.of(context)!.lecturaAjustes,
    icon: const Icon(LucideIcons.aLargeSmall),
  );

  /// Hay una tarjeta de papel a la vista: el fondo de la identidad, que no se
  /// ve, no se anima.
  bool get _papelAlaVista =>
      _fase == _Fase.reto ||
      (_pagina > 0 &&
          _tarjetas.isNotEmpty &&
          (_fase == _Fase.leyendo || _fase == _Fase.enviando));

  /// La barra de «Escuchar» sigue siendo la misma al pasar de la portada a una
  /// tarjeta, aunque cambie lo que tiene por encima.
  final GlobalKey _claveAudio = GlobalKey();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        TickerMode(
          enabled: !_papelAlaVista,
          child: const FondoIdentidad.conTexto(),
        ),
        switch (_fase) {
          _Fase.cargando => _marco(
            const Center(child: CircularProgressIndicator()),
          ),
          _Fase.error => _marco(_vistaError()),
          _Fase.leyendo || _Fase.enviando => _lectura(),
          _Fase.falloEnvio => _marco(_vistaFallo()),
          // El reto, en papel y con las barras del sistema a juego.
          _Fase.reto => BarrasSistema(
            arriba: _papel.bg,
            abajo: _papel.bg,
            child: HojaPapel(
              papel: _papel,
              factor: _ajustes.factor,
              child: Builder(
                builder: (_) => _marco(
                  _vistaReto(),
                  titulo: AppLocalizations.of(context)!.retoTitulo,
                  papel: _papel,
                ),
              ),
            ),
          ),
          _Fase.fin => _marco(_vistaFin()),
        },
      ],
    ),
  );

  /// Lo que no es una tarjeta: cerrar (y [titulo]) arriba y [hijo] debajo.
  Widget _marco(Widget hijo, {String? titulo, TokensContextuales? papel}) =>
      SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _botonCerrar(papel?.text),
                if (titulo != null)
                  Expanded(
                    child: Text(
                      titulo,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: (papel ?? tintas(context)).textMuted,
                      ),
                    ),
                  ),
                // «Aa» en el reto, que ocupa lo mismo que cerrar: el título
                // queda en medio.
                if (titulo != null)
                  if (papel != null)
                    _botonLectura(papel.text)
                  else
                    const SizedBox(width: 48),
              ],
            ),
            Expanded(child: hijo),
          ],
        ),
      );

  Widget _botonCerrar([Color? color]) => IconButton(
    key: const ValueKey('pildora_cerrar'),
    onPressed: _cerrar,
    color: color ?? tintas(context).text,
    tooltip: AppLocalizations.of(context)!.pildoraCerrar,
    icon: const Icon(LucideIcons.x),
  );

  /// [hijo] con su scroll, a lo ancho de una columna de lectura. Si cabe, en
  /// medio (o arriba, con [arriba]).
  Widget _conScroll(Widget Function(double alto) hijo, {bool arriba = false}) =>
      LayoutBuilder(
        builder: (context, hueco) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: hueco.maxHeight - AppSpacing.sm * 2,
            ),
            child: Align(
              alignment: arriba ? Alignment.topCenter : Alignment.center,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: hijo(hueco.maxHeight),
              ),
            ),
          ),
        ),
      );

  // ── Leyendo ──────────────────────────────────────────────────────────────

  Widget _lectura() {
    if (_tarjetas.isEmpty) {
      final l = AppLocalizations.of(context)!;
      return _marco(
        EstadoVacio(
          titulo: l.pildoraErrorAbrir,
          texto: l.pildoraVacia,
          textoAccion: l.pildoraVolver,
          alAccion: _cerrar,
        ),
      );
    }
    final rama = colorDeRama(context, _pildora!.resumen.rama?.color);
    final enPapel = _pagina > 0;
    final bg = enPapel ? _papel.bg : tokens(context).bg;
    final abajo = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_audioAbierto && _fase == _Fase.leyendo)
          KeyedSubtree(
            key: _claveAudio,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              child: BarraEscuchar(
                key: const ValueKey('pildora_audio'),
                url: _pildora!.audioUrl!,
                segundos: _pildora!.audioSegundos,
                alTerminar: _alTerminarAudio,
                alCerrar: () => setState(() => _audioAbierto = false),
              ),
            ),
          ),
        SafeArea(top: false, child: _botones()),
      ],
    );
    return BarrasSistema(
      arriba: _pagina == 0 ? rama : bg,
      abajo: bg,
      child: Column(
        children: [
          Expanded(
            child: NotificationListener<ScrollEndNotification>(
              onNotification: _alAsentar,
              child: PageView.builder(
                controller: _paginas,
                itemCount: _total,
                onPageChanged: _alPasar,
                itemBuilder: (_, i) => i == 0 ? _portada(rama) : _hoja(i),
              ),
            ),
          ),
          // Los botones, en el papel cuando se está en una tarjeta.
          if (enPapel)
            HojaPapel(papel: _papel, factor: _ajustes.factor, child: abajo)
          else
            abajo,
        ],
      ),
    );
  }

  Widget _portada(Color rama) {
    final encima = sobreRama(rama);
    return LayoutBuilder(
      builder: (context, hueco) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: hueco.maxHeight),
          child: PortadaPildora(
            pildora: _pildora!,
            rama: rama,
            alto: hueco.maxHeight,
            activa: _pagina == 0,
            cabecera: Row(
              children: [
                _botonCerrar(encima),
                const Spacer(),
                ..._acciones(encima, portada: true),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Una tarjeta, en papel: su fondo liso, su tema y sus tintas.
  Widget _hoja(int i) => HojaPapel(
    papel: _papel,
    factor: _ajustes.factor,
    child: Builder(builder: (context) => _contenidoHoja(context, i)),
  );

  Widget _contenidoHoja(BuildContext context, int i) {
    final tarjeta = _tarjetas[i - 1];
    final t = tintas(context);
    final rama = colorDeRama(context, _pildora!.resumen.rama?.color);
    // Con la letra muy grande (la del sistema o la de «Aa»), el dibujo cede
    // sitio al texto.
    final grande =
        MediaQuery.textScalerOf(context).scale(1) * _ajustes.factor > 1.3;
    final porPasos = _pasosDe(i);
    final paso = _pasoDe(i);
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Row(
            children: [
              _botonCerrar(t.text),
              Expanded(
                child: BarraSegmentos(
                  key: const ValueKey('pildora_progreso'),
                  total: _total,
                  hechos: i + 1,
                  ultimo: porPasos == null ? 1 : (paso + 1) / porPasos.pasos,
                  color: rama,
                  etiquetaSemantica: AppLocalizations.of(
                    context,
                  )!.pildoraProgreso(i + 1, _total),
                ),
              ),
              _botonLectura(t.text),
              ..._acciones(t.text),
            ],
          ),
          Expanded(
            child: ConMas(
              // Todas empiezan arriba, a la misma altura; solo el cierre de
              // Nori va en medio.
              arriba: tarjeta.tipo != TipoTarjeta.noriCierre,
              llena: porPasos != null,
              hijo: (alto) => switch (tarjeta.tipo) {
                _ when porPasos != null => PaginaPorPasos(
                  tarjeta: porPasos,
                  paso: paso,
                  rama: rama,
                  colorRama: _pildora!.resumen.rama?.color,
                  entero: i < _pagina || (i == _pagina && _yaVista),
                  activa: _pagina == i,
                  grande: grande,
                  alSeguir: _seguir,
                ),
                TipoTarjeta.ultima => PaginaFinal(
                  tarjeta: tarjeta,
                  rama: rama,
                  acciones: [_botonFuentes(), _botonCompartir()],
                  entre: _elegida == null
                      ? null
                      : SigoPensando(
                          opcion: _pregunta!.opciones[_elegida!],
                          sigue: _sigue,
                          rama: rama,
                          alDecidir: (v) => setState(() => _sigue = v),
                        ),
                ),
                TipoTarjeta.pregunta => TarjetaPregunta(
                  pregunta: _pregunta!,
                  elegida: _elegida,
                  rama: rama,
                  alElegir: (i) => setState(() {
                    _elegida = i;
                    _sigue = null;
                  }),
                ),
                TipoTarjeta.noriCierre => NoriDice(
                  texto: tarjeta.texto,
                  tamano: 160,
                  enLaPildora: true,
                ),
                TipoTarjeta.contenido ||
                TipoTarjeta.noriApertura ||
                TipoTarjeta.desconocida => PaginaContenido(
                  tarjeta: tarjeta,
                  rama: rama,
                  activa: _pagina == i,
                  // Que debajo del dibujo se vea que hay texto.
                  altoVisual: (alto * (grande ? 0.35 : 0.55)).clamp(
                    120.0,
                    420.0,
                  ),
                ),
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Los iconos de arriba a la derecha. Guardar, siempre; las fuentes y
  /// compartir, solo en la portada (en la tarjeta final van debajo, con su
  /// nombre).
  List<Widget> _acciones(Color color, {bool portada = false}) {
    final l = AppLocalizations.of(context)!;
    final guardada = _pildora!.resumen.guardada;
    final audio = _pildora!.audioUrl;
    return [
      if (audio != null && audio.trim().isNotEmpty && _fase == _Fase.leyendo)
        IconButton(
          key: const ValueKey('pildora_escuchar'),
          onPressed: _audioAbierto ? null : _escuchar,
          color: color,
          tooltip: l.escuchar,
          icon: const Icon(LucideIcons.headphones),
        ),
      if (portada) ...[
        IconButton(
          key: const ValueKey('pildora_fuentes'),
          onPressed: _verFuentes,
          color: color,
          tooltip: l.pildoraFuentes,
          icon: const Icon(LucideIcons.bookOpen),
        ),
        IconButton(
          key: const ValueKey('pildora_compartir'),
          onPressed: _compartir,
          color: color,
          tooltip: l.detalleCompartir,
          icon: const Icon(LucideIcons.share2),
        ),
      ],
      IconButton(
        key: const ValueKey('pildora_guardar'),
        onPressed: _guardar,
        color: color,
        tooltip: guardada ? l.guardadoQuitar : l.guardadoPoner,
        icon: Icon(guardada ? LucideIcons.bookmarkCheck : LucideIcons.bookmark),
      ),
    ];
  }

  Widget _botonFuentes() => TextButton.icon(
    key: const ValueKey('pildora_fuentes'),
    onPressed: _verFuentes,
    icon: const Icon(LucideIcons.bookOpen, size: 18),
    label: Text(AppLocalizations.of(context)!.pildoraFuentes),
  );

  Widget _botonCompartir() => TextButton.icon(
    key: const ValueKey('pildora_compartir'),
    onPressed: _compartir,
    icon: const Icon(LucideIcons.share2, size: 18),
    label: Text(AppLocalizations.of(context)!.detalleCompartir),
  );

  /// Los botones no son un extra del gesto: son la vía de quien no puede
  /// deslizar.
  Widget _botones() {
    final l = AppLocalizations.of(context)!;
    final enviando = _fase == _Fase.enviando;
    final ultima =
        _pagina == _total - 1 &&
        _pasoDe(_pagina) + 1 >= (_pasosDe(_pagina)?.pasos ?? 1);
    final enPregunta =
        _pagina > 0 &&
        _pagina <= _tarjetas.length &&
        _tarjetas[_pagina - 1].tipo == TipoTarjeta.pregunta;
    return Padding(
      // A ras de lo que se lee.
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (_pagina > 0) ...[
                IconButton.outlined(
                  key: const ValueKey('pildora_anterior'),
                  onPressed: enviando ? null : _volver,
                  tooltip: l.pildoraAnterior,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    shape: formaBotonIdentidad(identidad(context)),
                    side: BorderSide(
                      color: (_pagina > 0 ? _papel : tokens(context)).aroVacio,
                    ),
                  ),
                  icon: const Icon(LucideIcons.chevronLeft),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: ElevatedButton(
                  key: ValueKey(
                    ultima ? 'pildora_terminar' : 'pildora_siguiente',
                  ),
                  // Sobre el papel, el relleno se distingue a 3:1; si no (un
                  // papel oscuro con una identidad oscura), lleva borde.
                  style: _pagina > 0 && contraste(_papel.primary, _papel.bg) < 3
                      ? ElevatedButton.styleFrom(
                          side: BorderSide(color: _papel.aroVacio),
                        )
                      : null,
                  onPressed: enviando
                      ? null
                      : ultima
                      ? _pulsarTerminar
                      : _seguir,
                  child: enviando
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          ultima
                              ? _pildora!.retoInmediato == null
                                    ? l.pildoraTerminar
                                    : l.pildoraAlReto
                              : _pagina == 0
                              ? l.pildoraEmpezar
                              : enPregunta
                              ? l.preguntaSeguir
                              : l.pildoraSiguiente,
                        ),
                ),
              ),
            ],
          ),
          if (enPregunta && !ultima)
            TextButton(
              key: const ValueKey('pregunta_saltar'),
              onPressed: () {
                setState(() {
                  _elegida = null;
                  _sigue = null;
                });
                _irA(_pagina + 1);
              },
              child: Text(l.preguntaSaltar),
            ),
        ],
      ),
    );
  }

  // ── Lo que no es leer ────────────────────────────────────────────────────

  Widget _vistaError() {
    final l = AppLocalizations.of(context)!;
    return switch (_error!) {
      ErrorConocimiento(motivo: MotivoError.bandejaLlena, :final faltan) =>
        VistaFreno(
          faltan: faltan ?? 0,
          alResponder: _irALaBandeja,
          alVolver: () {
            unawaited(AnalyticsConocimiento.frenoDecision('volver'));
            _cerrar();
          },
        ),
      ErrorConocimiento(motivo: MotivoError.nivelCerrado) => EstadoVacio(
        titulo: l.nivelCerradoTitulo,
        texto: l.nivelCerradoTexto,
        textoAccion: l.pildoraVolver,
        alAccion: _cerrar,
      ),
      final e => ErrorCarga(
        error: e,
        onReintentar: _cargar,
        generico: l.pildoraErrorAbrir,
      ),
    };
  }

  /// A la vuelta se pide otra vez: si ya se puede, se abre sola.
  Future<void> _irALaBandeja() async {
    unawaited(AnalyticsConocimiento.frenoDecision('responder'));
    await abrirBandeja(context);
    if (mounted) await _cargar();
  }

  Widget _vistaFallo() {
    final l = AppLocalizations.of(context)!;
    return _conScroll(
      (_) => NoriDice(
        texto: l.pildoraFalloEnvio,
        estado: 'dormida',
        debajo: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              key: const ValueKey('pildora_reintentar'),
              onPressed: _terminar,
              child: Text(l.pildoraProbarOtraVez),
            ),
            TextButton(
              key: const ValueKey('pildora_listo'),
              onPressed: _cerrar,
              child: Text(l.pildoraDejarla),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vistaReto() {
    final l = AppLocalizations.of(context)!;
    final reto = _reto!;
    // Se abrió directamente en el reto: por si quiere volver a leerla.
    final sinLeer = _peticion == null;
    return ConMas(
      arriba: true,
      hijo: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sinLeer)
            TextButton(
              key: const ValueKey('pildora_releer'),
              onPressed: () => setState(() {
                _audioAbierto = false;
                _fase = _Fase.leyendo;
              }),
              child: Text(l.pildoraReleer),
            ),
          TarjetaReto(
            key: ValueKey('reto_${reto.id}'),
            reto: reto,
            textoContinuar: l.pildoraListo,
            alResponder: (r) {
              _premio = _premio + r.premio;
              _mirarAvisos();
            },
            alGanarLogros: _logros.anotar,
            alContinuar: () => _acabar(_Final.hecha),
            alDejarlo: () {
              unawaited(AnalyticsConocimiento.retoDejado(widget.pildoraId));
              _acabar(_Final.pegada);
            },
          ),
        ],
      ),
    );
  }

  Widget _vistaFin() {
    final l = AppLocalizations.of(context)!;
    final acento = colorDeRama(context, _pildora!.resumen.rama?.color);
    final hora = _aviso?.hora;
    final completa = _completa(_final);
    return FinPildora(
      titulo: switch (_final) {
        _ when completa && _apuntado => l.avisosApuntadoTitulo,
        // Lo que era antes de esta vez.
        _Final.leida when _pildora!.leida => l.pildoraFinReleida,
        _Final.leida => l.pildoraFin,
        _Final.hecha when _tarjetaAvisos && _diasRetos.contains(1) =>
          l.finMananaTitulo,
        _Final.hecha => l.finHecha,
        _Final.pegada => l.finPegada,
        _Final.guardada => l.finGuardada,
      },
      texto: switch (_final) {
        _ when completa && _apuntado && hora != null => l.avisosApuntadoTexto(
          hora,
        ),
        _Final.leida || _Final.hecha => null,
        _Final.pegada => l.finPegadaTexto,
        _Final.guardada => l.finGuardadaTexto,
      },
      estadoNori: switch (_final) {
        _Final.leida || _Final.hecha => 'exultante',
        _Final.pegada || _Final.guardada => 'dormida',
      },
      premio: _premio,
      racha: _apuntada?.racha?.dias ?? 0,
      subtema: _apuntada?.subtema,
      medallas: _apuntada?.medallas ?? const [],
      logrosMedallas: _apuntada?.logrosMedallas ?? const [],
      alVerLogro: (codigo) => unawaited(irALogro(context, codigo)),
      hanSalido: _apuntada?.hanSalido ?? false,
      diasRetos: _diasRetos,
      pregunta: completa && _tarjetaAvisos
          ? TarjetaAvisos(
              hora: hora,
              acento: acento,
              ocupada: _pidiendoAvisos,
              alAceptar: () => unawaited(_aceptarAvisos()),
              alRechazar: () => unawaited(_rechazarAvisos()),
            )
          : null,
      acento: acento,
      alOtra: _saliendo
          ? null
          : () => unawaited(_salir(PestanaConocimiento.match)),
      alBiblioteca: _saliendo
          ? null
          : () => unawaited(_salir(PestanaConocimiento.biblioteca)),
    );
  }
}
