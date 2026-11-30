import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/export.dart';
import '../utils/format.dart';
import '../widgets/common.dart';

/// 15 · Reportes — mismas funciones que Reportes.tsx.
class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});
  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

enum _Tipo { equipos, mantenimientos, costos }

const _meses = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto',
  'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
];

class _ReportesScreenState extends State<ReportesScreen> {
  _Tipo _tipo = _Tipo.equipos;
  DateTime _inicio = DateTime(DateTime.now().year, 1, 1);
  DateTime _fin = DateTime(DateTime.now().year, 12, 31);
  List<Equipo>? _equipos;
  List<Mantenimiento> _mants = [];
  String? _error;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([Api.getEquipos(), Api.getMantenimientos()]);
      if (!mounted) return;
      setState(() {
        _equipos = r[0] as List<Equipo>;
        _mants = r[1] as List<Mantenimiento>;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  bool _inRange(DateTime d) {
    final fin = DateTime(_fin.year, _fin.month, _fin.day, 23, 59, 59);
    return !d.isBefore(dayOnly(_inicio)) && !d.isAfter(fin);
  }

  List<Mantenimiento> get _mantsF => _mants.where((m) => _inRange(m.fecha)).toList();
  List<Equipo> get _equiposF =>
      (_equipos ?? []).where((e) => _inRange(e.fechaAdquisicion)).toList();

  String _nombre(String id) =>
      (_equipos ?? []).where((e) => e.id == id).firstOrNull?.nombre ??
      'Equipo no encontrado';

  List<double> get _costosPorMes => List.generate(
      12,
      (i) => _mantsF
          .where((m) => m.fecha.month == i + 1)
          .fold<double>(0, (s, m) => s + (m.costo ?? 0)));

  List<ReportRow> _rows() {
    switch (_tipo) {
      case _Tipo.equipos:
        return [
          for (final e in _equiposF)
            {
              'Equipo': e.nombre,
              'Marca': e.marca,
              'Modelo': e.modelo,
              'Serie': e.serie,
              'Area': e.area,
              'Ubicacion': e.ubicacion,
              'Estado': e.estado.name,
              'Criticidad': e.criticidad.name,
              'Fecha adquisicion': fDate(e.fechaAdquisicion),
              'Ultimo mantenimiento': fDate(e.ultimoMantenimiento),
              'Proximo mantenimiento': fDate(e.proximoMantenimiento),
            }
        ];
      case _Tipo.mantenimientos:
        return [
          for (final m in _mantsF)
            {
              'Equipo': _nombre(m.equipoId),
              'Tipo': m.tipo.name,
              'Fecha': fDate(m.fecha),
              'Tecnico': m.tecnicoResponsable,
              'Descripcion': m.descripcion,
              'Costo': fMoney(m.costo),
              'Duracion': m.duracion != null && m.duracion! > 0
                  ? fHours(m.duracion!)
                  : 'N/A',
              'Repuestos':
                  m.repuestos.isEmpty ? 'N/A' : m.repuestos.join(', '),
            }
        ];
      case _Tipo.costos:
        final costos = _costosPorMes;
        return [
          for (var i = 0; i < 12; i++) {'Mes': _meses[i], 'Costo': fMoney(costos[i])}
        ];
    }
  }

  String get _title => switch (_tipo) {
        _Tipo.equipos => 'Reporte de Inventario de Equipos',
        _Tipo.mantenimientos => 'Reporte de Mantenimientos',
        _Tipo.costos => 'Reporte de Analisis de Costos',
      };

  Future<void> _export(bool pdf) async {
    setState(() => _exporting = true);
    final title = '$_title (${toApiDate(_inicio)} a ${toApiDate(_fin)})';
    final filename = '${_tipo.name}-${toApiDate(_inicio)}-${toApiDate(_fin)}';
    try {
      if (pdf) {
        await exportPdf(title: title, rows: _rows(), filename: filename);
      } else {
        await exportExcel(title: title, rows: _rows(), filename: filename);
        if (mounted) showToast(context, 'Reporte Excel generado');
      }
    } catch (_) {
      if (mounted) showToast(context, 'No se pudo generar el reporte', error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _pickDate(bool inicio) async {
    final d = await showDatePicker(
      context: context,
      initialDate: inicio ? _inicio : _fin,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 5, 12, 31),
    );
    if (d != null) setState(() => inicio ? _inicio = d : _fin = d);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: AppBackground(
        child: Stack(children: [
          ListView(
            padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top, bottom: 120),
            children: [
              const TopBar(),
              const LargeTitle('Reportes',
                  subtitle:
                      'Genera reportes detallados y visualiza analisis estadisticos'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(children: [
                  for (final (t, label, icon, fg, bg) in [
                    (_Tipo.equipos, 'Inventario de equipos',
                        Icons.view_in_ar_outlined, c.info, c.infoSoft),
                    (_Tipo.mantenimientos, 'Mantenimientos',
                        Icons.build_outlined, c.tintText, c.tintSoft),
                    (_Tipo.costos, 'Análisis de costos',
                        Icons.bar_chart_rounded, c.success, c.successSoft),
                  ]) ...[
                    if (t != _Tipo.equipos) const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _tipo = t),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 112,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: _tipo == t ? c.tint : Colors.transparent,
                                width: 2),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              IconTile(icon, fg: fg, bg: bg, size: 34),
                              const Spacer(),
                              Text(label,
                                  maxLines: 2,
                                  style: context.t.labelLarge?.copyWith(
                                      fontSize: 13, height: 1.25)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 14),
              GroupCard(children: [
                PickerRow(
                    label: 'Fecha inicio',
                    value: fDate(_inicio),
                    onTap: () => _pickDate(true)),
                PickerRow(
                    label: 'Fecha fin',
                    value: fDate(_fin),
                    onTap: () => _pickDate(false)),
              ]),
              const SizedBox(height: 14),
              if (_error != null && _equipos == null)
                ErrorState(message: _error!, onRetry: _load)
              else if (_equipos == null)
                const SkeletonList(rows: 3)
              else
                ..._report(context),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BottomAction(
              child: Row(children: [
                Expanded(
                  flex: 2,
                  child: SoftButton(
                    label: 'Excel',
                    icon: Icons.table_chart_outlined,
                    tone: SoftTone.neutral,
                    height: 56,
                    onPressed:
                        _equipos == null || _exporting ? null : () => _export(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: GradientButton(
                    label: 'Exportar PDF',
                    icon: Icons.file_download_outlined,
                    loading: _exporting,
                    onPressed: _equipos == null ? null : () => _export(true),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  List<Widget> _report(BuildContext context) {
    final c = context.c;
    switch (_tipo) {
      case _Tipo.equipos:
        final porArea = <String, int>{};
        for (final e in _equiposF) {
          final a = e.area.isEmpty ? 'Sin area' : e.area;
          porArea[a] = (porArea[a] ?? 0) + 1;
        }
        final areas = porArea.entries.toList();
        return [
          _ChartCard(
            title: 'Distribución de equipos por área',
            child: areas.isEmpty
                ? const _NoData()
                : BarChart(BarChartData(
                    gridData: _grid(c),
                    borderData: FlBorderData(show: false),
                    titlesData: _titles(context,
                        bottom: (v) => v.toInt() < areas.length
                            ? areas[v.toInt()].key
                            : ''),
                    barTouchData: BarTouchData(enabled: true),
                    barGroups: [
                      for (var i = 0; i < areas.length; i++)
                        BarChartGroupData(x: i, barRods: [
                          BarChartRodData(
                            toY: areas[i].value.toDouble(),
                            color: const Color(0xFF3B82F6),
                            width: 18,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ]),
                    ],
                  )),
          ),
          const SectionLabel('Resumen de inventario'),
          if (_equiposF.isEmpty)
            const _NoData()
          else
            GroupCard(children: [
              for (final e in _equiposF.take(5))
                ListRow(
                  leading: EquipoArt(e.nombre, size: 42),
                  title: e.nombre,
                  subtitle:
                      '${e.area} · ${capitalize(e.criticidad.name)} · Últ. mant: ${fDate(e.ultimoMantenimiento)}',
                  trailing: EstadoPill(e.estado),
                ),
            ]),
        ];
      case _Tipo.mantenimientos:
        final prev = List.generate(
            12,
            (i) => _mantsF
                .where((m) =>
                    m.fecha.month == i + 1 &&
                    m.tipo == TipoMantenimiento.preventivo)
                .length
                .toDouble());
        final corr = List.generate(
            12,
            (i) => _mantsF
                .where((m) =>
                    m.fecha.month == i + 1 &&
                    m.tipo == TipoMantenimiento.correctivo)
                .length
                .toDouble());
        return [
          _ChartCard(
            title: 'Mantenimientos por tipo',
            legend: const [
              (Color(0xFF3B82F6), 'Preventivo'),
              (Color(0xFFEF4444), 'Correctivo'),
            ],
            child: _line(context, [
              (prev, const Color(0xFF3B82F6)),
              (corr, const Color(0xFFEF4444)),
            ]),
          ),
          const SizedBox(height: 14),
          StatRow([
            StatTile(label: 'Total', value: '${_mantsF.length}'),
            StatTile(
                label: 'Preventivos',
                value: '${prev.fold<double>(0, (a, b) => a + b).toInt()}',
                color: const Color(0xFF3B82F6)),
            StatTile(
                label: 'Correctivos',
                value: '${corr.fold<double>(0, (a, b) => a + b).toInt()}',
                color: const Color(0xFFEF4444)),
          ]),
        ];
      case _Tipo.costos:
        final costos = _costosPorMes;
        final total = costos.fold<double>(0, (a, b) => a + b);
        var maxI = 0, minI = 0;
        for (var i = 1; i < 12; i++) {
          if (costos[i] > costos[maxI]) maxI = i;
          if (costos[i] < costos[minI]) minI = i;
        }
        return [
          _ChartCard(
            title: 'Evolución de costos de mantenimiento',
            child: _line(context, [(costos, const Color(0xFF10B981))],
                money: true),
          ),
          const SizedBox(height: 14),
          StatRow([
            StatTile(label: 'Costo total', value: fMillions(total)),
            StatTile(label: 'Promedio mensual', value: fMillions(total / 12)),
          ]),
          const SizedBox(height: 10),
          StatRow([
            StatTile(label: 'Mes más alto', value: _meses[maxI]),
            StatTile(label: 'Mes más bajo', value: _meses[minI]),
          ]),
        ];
    }
  }

  FlGridData _grid(AppColors c) => FlGridData(
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: c.divider, strokeWidth: 1, dashArray: [4, 4]),
      );

  FlTitlesData _titles(BuildContext context,
      {required String Function(double) bottom, bool money = false}) {
    final style = context.t.bodySmall?.copyWith(fontSize: 10);
    return FlTitlesData(
      topTitles: const AxisTitles(),
      rightTitles: const AxisTitles(),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: money ? 44 : 28,
          getTitlesWidget: (v, meta) => Text(
              money
                  ? (v >= 1000000
                      ? '${(v / 1000000).toStringAsFixed(1)}M'
                      : v >= 1000
                          ? '${(v / 1000).toStringAsFixed(0)}k'
                          : v.toStringAsFixed(0))
                  : v % 1 == 0
                      ? v.toInt().toString()
                      : '',
              style: style),
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 26,
          interval: 1,
          getTitlesWidget: (v, meta) => Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(bottom(v),
                overflow: TextOverflow.ellipsis, style: style),
          ),
        ),
      ),
    );
  }

  Widget _line(BuildContext context, List<(List<double>, Color)> series,
      {bool money = false}) {
    final c = context.c;
    return LineChart(LineChartData(
      minY: 0,
      gridData: _grid(c),
      borderData: FlBorderData(show: false),
      titlesData: _titles(context,
          money: money,
          bottom: (v) => v % 1 == 0 && v >= 0 && v < 12
              ? _meses[v.toInt()].substring(0, 3)
              : ''),
      lineBarsData: [
        for (final (data, color) in series)
          LineChartBarData(
            spots: [for (var i = 0; i < 12; i++) FlSpot(i.toDouble(), data[i])],
            isCurved: true,
            preventCurveOverShooting: true,
            color: color,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData:
                BarAreaData(show: true, color: color.withValues(alpha: 0.08)),
          ),
      ],
    ));
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child, this.legend});
  final String title;
  final Widget child;
  final List<(Color, String)>? legend;
  @override
  Widget build(BuildContext context) => CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: context.t.titleMedium),
          if (legend != null) ...[
            const SizedBox(height: 6),
            Wrap(spacing: 14, children: [
              for (final (color, label) in legend!)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                      width: 9,
                      height: 9,
                      decoration:
                          BoxDecoration(color: color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(label, style: context.t.bodySmall),
                ]),
            ]),
          ],
          const SizedBox(height: 16),
          SizedBox(height: 210, child: child),
        ]),
      );
}

class _NoData extends StatelessWidget {
  const _NoData();
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text('Sin datos para el rango seleccionado',
              style: context.t.bodyMedium),
        ),
      );
}
