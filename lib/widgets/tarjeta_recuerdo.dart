import 'package:flutter/material.dart';
import 'package:norday_flutter_core/norday_flutter_core.dart';

import '../l10n/app_localizations.dart';
import '../models/recuerdo.dart';
import '../theme/color_rama.dart';
import 'texto_pildora.dart';

/// «¿Te acuerdas de esta idea?»: el gancho de la última píldora de
/// otro día, para intentarlo de memoria; al pulsar «Ver la idea», su frase. Sin
/// nota ni monedas, y se puede saltar.
class TarjetaRecuerdo extends StatefulWidget {
  const TarjetaRecuerdo({
    super.key,
    required this.recuerdo,
    required this.alAcordarse,
    required this.alReleer,
    required this.alSaltar,
  });

  final Recuerdo recuerdo;
  final VoidCallback alAcordarse;
  final VoidCallback alReleer;
  final VoidCallback alSaltar;

  @override
  State<TarjetaRecuerdo> createState() => _TarjetaRecuerdoState();
}

class _TarjetaRecuerdoState extends State<TarjetaRecuerdo> {
  bool _vista = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = tokens(context);
    final id = identidad(context);
    final letra = Theme.of(context).textTheme;
    final r = widget.recuerdo;
    final rama = colorDeRama(context, r.color);
    final encima = sobreRama(rama);
    final pregunta = r.gancho.isEmpty ? r.titulo : r.gancho;
    return LayoutBuilder(
      builder: (context, hueco) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: hueco.maxHeight),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Es Nori quien lo pregunta. Con la letra grande, cede el sitio.
                  if (MediaQuery.textScalerOf(context).scale(1) <= 1.3)
                    ExcludeSemantics(
                      child: Center(
                        child: ValueListenableBuilder<String?>(
                          valueListenable: faseMascotaNotifier,
                          builder: (context, fase, _) => MascotaAnimadaViva(
                            fase: fase ?? 'CRIA',
                            estado: 'feliz',
                            tamano: 120,
                            vestida: true,
                            permiteToque: false,
                          ),
                        ),
                      ),
                    ),
                  Semantics(
                    header: true,
                    child: Text(
                      l.recuerdoTitulo,
                      textAlign: TextAlign.center,
                      style: letra.headlineSmall?.copyWith(color: t.text),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SuperficieIdentidad(
                    elegible: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          pregunta,
                          style: letra.titleLarge?.copyWith(color: t.text),
                        ),
                        if (pregunta != r.titulo && r.titulo.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            r.titulo,
                            style: letra.bodyMedium?.copyWith(
                              color: t.textMuted,
                            ),
                          ),
                        ],
                        if (_vista) ...[
                          const SizedBox(height: AppSpacing.md),
                          Semantics(
                            liveRegion: true,
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                color: rama,
                                shape: formaIdentidad(
                                  id,
                                  radio: id.radioSecundario,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: TextoPildora(
                                  r.idea,
                                  estilo: letra.titleLarge?.copyWith(
                                    height: 1.3,
                                  ),
                                  color: encima,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ElevatedButton(
                    key: ValueKey(_vista ? 'recuerdo_si' : 'recuerdo_ver'),
                    onPressed: _vista
                        ? widget.alAcordarse
                        : () => setState(() => _vista = true),
                    child: Text(_vista ? l.recuerdoSi : l.recuerdoVer),
                  ),
                  TextButton(
                    key: ValueKey(_vista ? 'recuerdo_releer' : 'recuerdo_no'),
                    onPressed: _vista ? widget.alReleer : widget.alSaltar,
                    child: Text(_vista ? l.recuerdoReleer : l.recuerdoNo),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
