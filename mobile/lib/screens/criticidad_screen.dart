import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'equipos/equipo_detalle_screen.dart';

/// 13 · Criticidad — mismo contenido que Criticidad.tsx.
class CriticidadScreen extends StatefulWidget {
  const CriticidadScreen({super.key});
  @override
  State<CriticidadScreen> createState() => _CriticidadScreenState();
}

class _CriticidadScreenState extends State<CriticidadScreen> {
  List<Equipo>? _equipos;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await Api.getEquipos();
      if (!mounted) return;
      setState(() {
        _equipos = data;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final all = _equipos ?? [];
    List<Equipo> by(Criticidad k) => all.where((e) => e.criticidad == k).toList();
    String pct(int n) =>
        all.isEmpty ? '0.0%' : '${(n / all.length * 100).toStringAsFixed(1)}%';

    const sections = [
      (
        Criticidad.alta,
        'Equipos de alta criticidad',
        'Equipos esenciales para la operación hospitalaria que requieren monitoreo constante'
      ),
      (
        Criticidad.media,
        'Equipos de criticidad media',
        'Equipos importantes para la operación que tienen alternativas disponibles'
      ),
      (
        Criticidad.baja,
        'Equipos de baja criticidad',
        'Equipos auxiliares o de soporte con impacto limitado en la operación'
      ),
    ];

    return Scaffold(
      body: AppBackground(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top, bottom: 40),
            children: [
              const TopBar(),
              LargeTitle('Criticidad',
                  subtitle:
                      'Clasificación de equipos por nivel de criticidad operacional${_equipos == null ? '' : ' · ${all.length} equipos'}'),
              if (_error != null && _equipos == null)
                ErrorState(message: _error!, onRetry: _load)
              else if (_equipos == null)
                const SkeletonList(rows: 4)
              else ...[
                StatRow([
                  for (final (k, _, _) in sections)
                    Builder(builder: (context) {
                      final n = by(k).length;
                      return _CritStat(
                          k: k,
                          label: capitalize(k.name),
                          value: n,
                          pct: pct(n));
                    }),
                ]),
                const SizedBox(height: 14),
                CardBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Distribución de criticidad',
                          style: context.t.titleMedium),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          height: 18,
                          child: all.isEmpty
                              ? Container(color: c.field)
                              : Row(children: [
                                  for (final (k, _, _) in sections)
                                    if (by(k).isNotEmpty)
                                      Expanded(
                                        flex: by(k).length,
                                        child: Container(
                                            color: criticidadColors(context, k)
                                                .fg),
                                      ),
                                ]),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final (k, title, desc) in sections) ...[
                  SectionLabel(title,
                      dotColor: criticidadColors(context, k).fg,
                      trailing: Text('${by(k).length}',
                          style: context.t.bodySmall)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                    child: Text(desc, style: context.t.bodySmall),
                  ),
                  if (by(k).isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text('Sin equipos en este nivel',
                          style: context.t.bodyMedium),
                    )
                  else
                    GroupCard(children: [
                      for (final e in by(k))
                        ListRow(
                          leading: EquipoArt(e.nombre, size: 44),
                          title: e.nombre,
                          subtitle: k == Criticidad.alta
                              ? '${e.ubicacion} · Próx. mant: ${fDate(e.proximoMantenimiento)}'
                              : e.ubicacion,
                          trailing: k == Criticidad.alta
                              ? EstadoPill(e.estado)
                              : null,
                          chevron: true,
                          onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                      EquipoDetalleScreen(equipoId: e.id))),
                        ),
                    ]),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CritStat extends StatelessWidget {
  const _CritStat(
      {required this.k,
      required this.label,
      required this.value,
      required this.pct});
  final Criticidad k;
  final String label;
  final int value;
  final String pct;
  @override
  Widget build(BuildContext context) {
    final col = criticidadColors(context, k);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: col.bg, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: context.t.labelLarge?.copyWith(color: col.fg)),
        const SizedBox(height: 2),
        Text('$value',
            style: context.t.headlineMedium?.copyWith(color: col.fg)),
        Text(pct, style: context.t.bodySmall?.copyWith(color: col.fg)),
      ]),
    );
  }
}
