import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'shell.dart';

/// 12 · Alertas — mismas funciones que Alertas.tsx: filtro por prioridad,
/// marcar una como leída y marcar todas.
class AlertasScreen extends StatefulWidget {
  const AlertasScreen({super.key});
  @override
  State<AlertasScreen> createState() => _AlertasScreenState();
}

class _AlertasScreenState extends State<AlertasScreen> {
  List<Alerta>? _alertas;
  String? _error;
  Criticidad? _filtro; // null = todas

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await Api.getAlertas();
      if (!mounted) return;
      setState(() {
        _alertas = data;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _syncBadge() =>
      unreadAlerts.value = _alertas!.where((a) => !a.leida).length;

  Future<void> _marcar(Alerta a) async {
    try {
      final updated = await Api.markAlertaRead(a.id);
      setState(() {
        _alertas = [for (final x in _alertas!) x.id == a.id ? updated : x];
        _syncBadge();
      });
      if (mounted) showToast(context, 'Alerta marcada como leida');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  Future<void> _marcarTodas() async {
    try {
      await Api.markAllAlertasRead();
      setState(() {
        _alertas = [for (final x in _alertas!) x.copyWith(leida: true)];
        _syncBadge();
      });
      if (mounted) showToast(context, 'Todas las alertas marcadas como leidas');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final all = _alertas ?? [];
    final list =
        all.where((a) => _filtro == null || a.prioridad == _filtro).toList();
    int count(Criticidad p) => all.where((a) => a.prioridad == p).length;
    final noLeidas = all.where((a) => !a.leida).length;

    return AppBackground(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top, bottom: navBarSpace),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SizedBox(
                height: 48,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    color: c.card.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: noLeidas == 0 ? null : _marcarTodas,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 11),
                        child: Text('Marcar todas',
                            style: context.t.labelLarge?.copyWith(
                                color: noLeidas == 0 ? c.text2 : c.tintText)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            LargeTitle('Alertas',
                subtitle: _alertas == null
                    ? null
                    : '${all.length} en total · $noLeidas sin leer'),
            Segmented<Criticidad?>(
              value: _filtro,
              onChanged: (v) => setState(() => _filtro = v),
              options: [
                (null, 'Todas'),
                (Criticidad.alta, 'Alta · ${count(Criticidad.alta)}'),
                (Criticidad.media, 'Media · ${count(Criticidad.media)}'),
                (Criticidad.baja, 'Baja · ${count(Criticidad.baja)}'),
              ],
            ),
            const SizedBox(height: 8),
            if (_error != null && _alertas == null)
              ErrorState(message: _error!, onRetry: _load)
            else if (_alertas == null)
              const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: SkeletonList(rows: 5))
            else if (list.isEmpty)
              const EmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: 'No hay alertas en esta categoria')
            else
              ..._grouped(context, list),
          ],
        ),
      ),
    );
  }

  /// Agrupa visualmente por prioridad (Urgente / Media / Baja).
  List<Widget> _grouped(BuildContext context, List<Alerta> list) {
    final c = context.c;
    const groups = [
      (Criticidad.alta, 'Prioridad alta'),
      (Criticidad.media, 'Prioridad media'),
      (Criticidad.baja, 'Prioridad baja'),
    ];
    final colors = {
      Criticidad.alta: c.urgent,
      Criticidad.media: const Color(0xFFE5A400),
      Criticidad.baja: c.info,
    };
    return [
      for (final (p, label) in groups)
        if (list.any((a) => a.prioridad == p)) ...[
          SectionLabel(label, dotColor: colors[p]),
          GroupCard(children: [
            for (final a in list.where((a) => a.prioridad == p))
              _AlertaRow(alerta: a, onRead: () => _marcar(a)),
          ]),
        ],
    ];
  }
}

class _AlertaRow extends StatelessWidget {
  const _AlertaRow({required this.alerta, required this.onRead});
  final Alerta alerta;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final k = criticidadColors(context, alerta.prioridad);
    final icon = switch (alerta.tipo) {
      TipoAlerta.mantenimiento_vencido => Icons.schedule_rounded,
      TipoAlerta.equipo_inactivo => Icons.block_rounded,
      TipoAlerta.mantenimiento_proximo => Icons.calendar_month_outlined,
      TipoAlerta.equipo_critico => Icons.warning_amber_rounded,
    };
    return Opacity(
      opacity: alerta.leida ? 0.62 : 1,
      child: ListRow(
        leading: IconTile(icon, fg: k.fg, bg: k.bg, size: 44),
        title: alerta.equipoNombre,
        subtitle: alerta.mensaje,
        bottom: Text(fDate(alerta.fecha), style: context.t.bodySmall),
        trailing: alerta.leida
            ? Icon(Icons.done_all_rounded, color: c.text2, size: 20)
            : Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: c.tint, shape: BoxShape.circle)),
                IconButton(
                  tooltip: 'Marcar como leida',
                  icon: Icon(Icons.check_circle_outline_rounded,
                      color: c.tintText),
                  onPressed: onRead,
                ),
              ]),
      ),
    );
  }
}
