import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';

/// 14 · Bitácora — mismo contenido que Bitacora.tsx (solo lectura).
class BitacoraScreen extends StatefulWidget {
  const BitacoraScreen({super.key});
  @override
  State<BitacoraScreen> createState() => _BitacoraScreenState();
}

class _BitacoraScreenState extends State<BitacoraScreen> {
  List<Bitacora>? _items;
  List<Equipo> _equipos = [];
  String? _error;
  bool _searching = false;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([Api.getBitacoras(), Api.getEquipos()]);
      if (!mounted) return;
      setState(() {
        _items = r[0] as List<Bitacora>;
        _equipos = r[1] as List<Equipo>;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  String _equipo(String id) =>
      _equipos.where((e) => e.id == id).firstOrNull?.nombre ??
      'Equipo no encontrado';

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final all = _items ?? [];
    final now = DateTime.now();
    final q = _q.toLowerCase();
    final list = q.isEmpty
        ? all
        : all
            .where((b) => [b.accion, b.detalles, b.usuario, _equipo(b.equipoId)]
                .any((s) => s.toLowerCase().contains(q)))
            .toList();
    final groups = <DateTime, List<Bitacora>>{};
    for (final b in list) {
      groups.putIfAbsent(dayOnly(b.fecha), () => []).add(b);
    }

    return Scaffold(
      body: AppBackground(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top, bottom: 40),
            children: [
              TopBar(actions: [
                CircleIconButton(
                  icon: _searching ? Icons.close_rounded : Icons.search_rounded,
                  tooltip: 'Buscar en bitácora',
                  onPressed: () => setState(() {
                    _searching = !_searching;
                    if (!_searching) _q = '';
                  }),
                ),
              ]),
              const LargeTitle('Bitácora',
                  subtitle:
                      'Registro cronológico de todas las actividades y operaciones'),
              if (_searching) ...[
                SearchField(
                    hint: 'Buscar en bitácora...',
                    onChanged: (v) => setState(() => _q = v)),
                const SizedBox(height: 12),
              ],
              if (_error != null && _items == null)
                ErrorState(message: _error!, onRetry: _load)
              else if (_items == null)
                const SkeletonList(rows: 5)
              else ...[
                StatRow([
                  StatTile(label: 'Registros', value: '${all.length}'),
                  StatTile(
                      label: 'Este mes',
                      value:
                          '${all.where((b) => b.fecha.month == now.month && b.fecha.year == now.year).length}'),
                  StatTile(
                      label: 'Con firma',
                      value: '${all.where((b) => b.firmaDigital != null).length}'),
                  StatTile(
                      label: 'Usuarios',
                      value: '${all.map((b) => b.usuario).toSet().length}'),
                ]),
                if (list.isEmpty)
                  const EmptyState(
                      icon: Icons.history_rounded,
                      title: 'No hay registros en la bitácora')
                else
                  for (final entry in groups.entries) ...[
                    SectionLabel(dayGroupLabel(entry.key)),
                    GroupCard(children: [
                      for (final b in entry.value)
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Avatar(initials(b.usuario), size: 40),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text.rich(TextSpan(
                                      style: context.t.bodyLarge,
                                      children: [
                                        TextSpan(
                                            text: b.usuario,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                        TextSpan(text: ' · ${b.accion}'),
                                      ],
                                    )),
                                    const SizedBox(height: 2),
                                    Text(_equipo(b.equipoId),
                                        style: context.t.bodyMedium),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                          color: c.neutralSoft,
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                      child: Text(b.detalles,
                                          style: context.t.bodySmall
                                              ?.copyWith(color: c.ink)),
                                    ),
                                    if (b.firmaDigital != null) ...[
                                      const SizedBox(height: 6),
                                      Pill('✓ Firmado · ${b.firmaDigital}',
                                          fg: c.success, bg: c.successSoft),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(fTime(b.fecha), style: context.t.bodySmall),
                            ],
                          ),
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
