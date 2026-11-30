import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/api.dart';
import '../../services/session.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'mantenimiento_form_screen.dart';

/// 11b · Mantenimientos — mismas funciones que Mantenimientos.tsx.
class MantenimientosScreen extends StatefulWidget {
  const MantenimientosScreen({super.key});
  @override
  State<MantenimientosScreen> createState() => _MantenimientosScreenState();
}

class _MantenimientosScreenState extends State<MantenimientosScreen> {
  List<Mantenimiento>? _mants;
  List<Equipo> _equipos = [];
  String? _error;
  TipoMantenimiento? _filtro;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([Api.getMantenimientos(), Api.getEquipos()]);
      if (!mounted) return;
      setState(() {
        _mants = r[0] as List<Mantenimiento>;
        _equipos = r[1] as List<Equipo>;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  String _nombre(String equipoId) =>
      _equipos.where((e) => e.id == equipoId).firstOrNull?.nombre ??
      'Equipo no encontrado';

  Future<void> _crear() async {
    final saved = await MantenimientoFormScreen.open(context, equipos: _equipos);
    if (saved == true) _load();
  }

  Future<void> _acciones(Mantenimiento m) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_nombre(m.equipoId), style: ctx.t.titleLarge),
            Text('${tipoLabel(m.tipo)} · ${fDate(m.fecha)}',
                style: ctx.t.bodyMedium),
            const SizedBox(height: 18),
            SoftButton(
                label: 'Editar mantenimiento',
                icon: Icons.edit_outlined,
                onPressed: () => Navigator.pop(ctx, 'edit')),
            const SizedBox(height: 10),
            SoftButton(
                label: 'Eliminar',
                icon: Icons.delete_outline_rounded,
                tone: SoftTone.danger,
                onPressed: () => Navigator.pop(ctx, 'delete')),
          ]),
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'edit') {
      final saved = await MantenimientoFormScreen.open(context,
          equipos: _equipos, editing: m);
      if (saved == true) _load();
      return;
    }
    final ok = await confirmDialog(
      context,
      title: 'Eliminar Mantenimiento',
      message:
          'Esta accion eliminara el mantenimiento de ${_nombre(m.equipoId)}. No se puede deshacer.',
    );
    if (!ok) return;
    try {
      await Api.deleteMantenimiento(m.id);
      setState(() => _mants!.removeWhere((x) => x.id == m.id));
      if (mounted) showToast(context, 'Mantenimiento eliminado exitosamente');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final canManage = Session.instance.user!.isIngeniero;
    final all = _mants ?? [];
    final now = DateTime.now();
    final list = all.where((m) => _filtro == null || m.tipo == _filtro).toList();
    final prev = all.where((m) => m.tipo == TipoMantenimiento.preventivo).length;
    final corr = all.where((m) => m.tipo == TipoMantenimiento.correctivo).length;
    final mes = all
        .where((m) => m.fecha.month == now.month && m.fecha.year == now.year)
        .length;

    // Agrupar por día (más reciente primero, como llega de la API).
    final groups = <DateTime, List<Mantenimiento>>{};
    for (final m in list) {
      groups.putIfAbsent(dayOnly(m.fecha), () => []).add(m);
    }

    return Scaffold(
      body: AppBackground(
        child: Stack(children: [
          RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top,
                  bottom: canManage ? 120 : 40),
              children: [
                const TopBar(),
                const LargeTitle('Mantenimientos',
                    subtitle:
                        'Registro y seguimiento de mantenimientos preventivos y correctivos'),
                StatRow([
                  StatTile(label: 'Total', value: '${all.length}'),
                  StatTile(
                      label: 'Preventivos',
                      value: '$prev',
                      color: const Color(0xFF3B82F6)),
                  StatTile(
                      label: 'Correctivos',
                      value: '$corr',
                      color: const Color(0xFFF59E0B)),
                  StatTile(label: 'Este mes', value: '$mes'),
                ]),
                const SizedBox(height: 14),
                Segmented<TipoMantenimiento?>(
                  value: _filtro,
                  onChanged: (v) => setState(() => _filtro = v),
                  options: const [
                    (null, 'Todos'),
                    (TipoMantenimiento.preventivo, 'Preventivo'),
                    (TipoMantenimiento.correctivo, 'Correctivo'),
                  ],
                ),
                if (_error != null && _mants == null)
                  ErrorState(message: _error!, onRetry: _load)
                else if (_mants == null)
                  const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: SkeletonList(rows: 5))
                else if (list.isEmpty)
                  const EmptyState(
                      icon: Icons.build_outlined,
                      title: 'No hay mantenimientos registrados')
                else
                  for (final entry in groups.entries) ...[
                    SectionLabel(dayGroupLabel(entry.key),
                        trailing: Text('${entry.value.length}',
                            style: context.t.bodySmall)),
                    GroupCard(children: [
                      for (final m in entry.value)
                        ListRow(
                          leading: EquipoArt(_nombre(m.equipoId), size: 48),
                          title: _nombre(m.equipoId),
                          subtitle: m.descripcion,
                          onTap: canManage ? () => _acciones(m) : null,
                          trailing: m.costo != null && m.costo! > 0
                              ? Text(fMoney(m.costo),
                                  style: context.t.labelLarge)
                              : null,
                          bottom: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    m.tipo == TipoMantenimiento.preventivo
                                        ? Pill('Preventivo',
                                            fg: c.info, bg: c.infoSoft)
                                        : Pill('Correctivo',
                                            fg: c.urgent, bg: c.urgentSoft),
                                    Text(
                                      [
                                        'Técnico: ${m.tecnicoResponsable}',
                                        if (m.duracion != null &&
                                            m.duracion! > 0)
                                          fHours(m.duracion!),
                                      ].join(' · '),
                                      style: context.t.bodySmall,
                                    ),
                                  ]),
                              if (m.observaciones != null &&
                                  m.observaciones!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(m.observaciones!,
                                    style: context.t.bodySmall),
                              ],
                              if (m.repuestos.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Wrap(spacing: 6, runSpacing: 4, children: [
                                  for (final r in m.repuestos)
                                    Pill(r, fg: c.text2, bg: c.neutralSoft),
                                ]),
                              ],
                            ],
                          ),
                        ),
                    ]),
                  ],
              ],
            ),
          ),
          if (canManage)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: BottomAction(
                child: GradientButton(
                  label: 'Registrar mantenimiento',
                  icon: Icons.add_rounded,
                  onPressed: _mants == null ? null : _crear,
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
