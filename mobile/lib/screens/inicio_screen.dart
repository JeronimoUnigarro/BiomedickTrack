import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'equipos/equipo_detalle_screen.dart';
import 'perfil_screen.dart';
import 'shell.dart';

/// 06 · Inicio (Dashboard) — mismos datos que Dashboard.tsx.
class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});
  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  List<Equipo>? _equipos;
  List<Mantenimiento> _mants = [];
  List<Alerta> _alertas = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait(
          [Api.getEquipos(), Api.getMantenimientos(), Api.getAlertas()]);
      if (!mounted) return;
      setState(() {
        _equipos = r[0] as List<Equipo>;
        _mants = r[1] as List<Mantenimiento>;
        _alertas = r[2] as List<Alerta>;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Session.instance.user!;
    return AppBackground(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 12,
              bottom: navBarSpace),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(fLongToday(DateTime.now()),
                          style: context.t.bodyMedium),
                      const SizedBox(height: 2),
                      Text('Hola, ${user.nombre}',
                          style: context.t.headlineMedium),
                    ],
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Perfil',
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const PerfilScreen())),
                    child: Avatar(user.iniciales, size: 48, ring: true),
                  ),
                ),
              ]),
            ),
            if (_error != null && _equipos == null)
              ErrorState(message: _error!, onRetry: _load)
            else if (_equipos == null) ...[
              const SkeletonList(rows: 3),
              const SizedBox(height: 12),
              const SkeletonList(rows: 2),
            ] else
              ..._content(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context) {
    final c = context.c;
    final equipos = _equipos!;
    final now = DateTime.now();
    bool thisMonth(DateTime d) => d.month == now.month && d.year == now.year;

    final activos = equipos.where((e) => e.estado == EstadoEquipo.activo).length;
    final enMant =
        equipos.where((e) => e.estado == EstadoEquipo.mantenimiento).length;
    final inactivos =
        equipos.where((e) => e.estado == EstadoEquipo.inactivo).length;
    final criticos =
        equipos.where((e) => e.criticidad == Criticidad.alta).length;
    final media = equipos.where((e) => e.criticidad == Criticidad.media).length;
    final baja = equipos.where((e) => e.criticidad == Criticidad.baja).length;
    final mantsMes = _mants.where((m) => thisMonth(m.fecha)).toList();
    final costoMes = mantsMes.fold<double>(0, (s, m) => s + (m.costo ?? 0));

    final noLeidas = _alertas.where((a) => !a.leida).toList()
      ..sort((a, b) => a.prioridad.index.compareTo(b.prioridad.index));
    final altas = noLeidas.where((a) => a.prioridad == Criticidad.alta).length;

    return [
      if (noLeidas.isNotEmpty) ...[
        CardBox(
          color: Color.alphaBlend(c.urgentSoft.withValues(alpha: 0.55), c.card),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconTile(Icons.warning_amber_rounded,
                  fg: c.urgent, bg: c.urgentSoft, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Atención inmediata', style: context.t.titleMedium),
                    Text(
                        '${noLeidas.length} alertas sin leer · $altas de prioridad alta',
                        style: context.t.bodyMedium),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => AppShell.of(context)?.goTo(2),
                child: Text('Ver ${noLeidas.length}'),
              ),
            ]),
            const SizedBox(height: 6),
            for (final (i, a) in noLeidas.take(3).indexed) ...[
              if (i > 0) const Divider(),
              ListRow(
                leading: EquipoArt(a.equipoNombre, size: 46),
                title: a.equipoNombre,
                subtitle: a.mensaje,
                trailing: _PrioridadPill(a.prioridad),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => EquipoDetalleScreen(equipoId: a.equipoId))),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 14),
      ],
      CardBox(
        child: Row(children: [
          SizedBox(
            width: 128,
            height: 128,
            child: CustomPaint(
              painter: _DonutPainter(
                values: [activos, enMant, inactivos],
                colors: [c.success, const Color(0xFFE5A400), c.urgent],
                track: c.field,
              ),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${equipos.length}', style: context.t.headlineMedium),
                  Text('equipos', style: context.t.bodySmall),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Estado de equipos', style: context.t.titleMedium),
                const SizedBox(height: 8),
                _Legend(c.success, 'Activos', activos),
                _Legend(const Color(0xFFE5A400), 'En mantenimiento', enMant),
                _Legend(c.urgent, 'Inactivos', inactivos),
              ],
            ),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      StatRow([
        StatTile(label: 'Equipos críticos', value: '$criticos', color: c.urgent),
        StatTile(label: 'Mant. este mes', value: '${mantsMes.length}'),
        StatTile(label: 'Costo mant. mes', value: fMillions(costoMes)),
      ]),
      const SizedBox(height: 14),
      CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nivel de criticidad', style: context.t.titleMedium),
            const SizedBox(height: 12),
            _Bar('Alta', criticos, equipos.length, c.urgent),
            _Bar('Media', media, equipos.length, const Color(0xFFE5A400)),
            _Bar('Baja', baja, equipos.length, c.info),
          ],
        ),
      ),
      const SectionLabel('Actividad reciente'),
      if (_mants.isEmpty)
        const EmptyState(
            icon: Icons.build_outlined,
            title: 'Sin mantenimientos registrados')
      else
        GroupCard(children: [
          for (final m in _mants.take(5))
            Builder(builder: (context) {
              final eq = equipos.where((e) => e.id == m.equipoId).firstOrNull;
              return ListRow(
                leading: EquipoArt(eq?.nombre ?? '', size: 46),
                title: eq?.nombre ?? 'Equipo no encontrado',
                subtitle:
                    '${m.descripcion}\n${m.tecnicoResponsable} · ${fDate(m.fecha)}',
                trailing: _TipoPill(m.tipo),
                onTap: eq == null
                    ? null
                    : () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => EquipoDetalleScreen(equipoId: eq.id))),
              );
            }),
        ]),
    ];
  }
}

class _PrioridadPill extends StatelessWidget {
  const _PrioridadPill(this.p);
  final Criticidad p;
  @override
  Widget build(BuildContext context) {
    final k = criticidadColors(context, p);
    return Pill(capitalize(p.name), fg: k.fg, bg: k.bg, dot: p == Criticidad.alta);
  }
}

class _TipoPill extends StatelessWidget {
  const _TipoPill(this.t);
  final TipoMantenimiento t;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return t == TipoMantenimiento.preventivo
        ? Pill('Preventivo', fg: c.info, bg: c.infoSoft)
        : Pill('Correctivo', fg: c.urgent, bg: c.urgentSoft);
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label, this.value);
  final Color color;
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: context.t.bodyMedium)),
          Text('$value', style: context.t.titleMedium),
        ]),
      );
}

class _Bar extends StatelessWidget {
  const _Bar(this.label, this.value, this.total, this.color);
  final String label;
  final int value;
  final int total;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final f = total == 0 ? 0.0 : value / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        SizedBox(width: 56, child: Text(label, style: context.t.bodyMedium)),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(children: [
              Container(height: 12, color: context.c.field),
              FractionallySizedBox(
                widthFactor: f,
                child: Container(height: 12, color: color),
              ),
            ]),
          ),
        ),
        SizedBox(
          width: 40,
          child: Text('$value',
              textAlign: TextAlign.right, style: context.t.titleMedium),
        ),
      ]),
    );
  }
}

/// Anillo de inventario que se dibuja al abrir Inicio.
class _DonutPainter extends CustomPainter {
  _DonutPainter(
      {required this.values, required this.colors, required this.track});
  final List<int> values;
  final List<Color> colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, base);
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return;
    var start = -math.pi / 2;
    const gap = 0.04;
    for (var i = 0; i < values.length; i++) {
      if (values[i] == 0) continue;
      final sweep = values[i] / total * math.pi * 2;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt
        ..color = colors[i];
      final hasGap = values.where((v) => v > 0).length > 1;
      canvas.drawArc(arcRect, start, hasGap ? sweep - gap : sweep, false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.values.toString() != values.toString() || old.track != track;
}
