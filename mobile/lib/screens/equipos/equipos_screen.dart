import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/api.dart';
import '../../services/session.dart';
import '../../theme/app_theme.dart';
import '../../utils/export.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../shell.dart';
import 'equipo_detalle_screen.dart';
import 'equipo_form_screen.dart';

/// 09 · Equipos — mismas funciones que Equipos.tsx.
class EquiposScreen extends StatefulWidget {
  const EquiposScreen({super.key});
  @override
  State<EquiposScreen> createState() => _EquiposScreenState();
}

class _EquiposScreenState extends State<EquiposScreen> {
  List<Equipo>? _equipos;
  String? _error;
  String _search = '';
  EstadoEquipo? _estado; // null = todos
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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

  List<Equipo> get _filtered {
    final q = _search.toLowerCase();
    return (_equipos ?? []).where((e) {
      final matches = e.nombre.toLowerCase().contains(q) ||
          e.marca.toLowerCase().contains(q) ||
          e.serie.toLowerCase().contains(q);
      return matches && (_estado == null || e.estado == _estado);
    }).toList();
  }

  Future<void> _export() async {
    final rows = _filtered.isNotEmpty ? _filtered : (_equipos ?? []);
    try {
      await exportPdf(
        title: 'Reporte de Equipos',
        filename: 'equipos',
        rows: [
          for (final e in rows)
            {
              'Equipo': e.nombre,
              'Marca': e.marca,
              'Modelo': e.modelo,
              'Serie': e.serie,
              'Area': e.area,
              'Ubicacion': e.ubicacion,
              'Estado': e.estado.name,
              'Criticidad': e.criticidad.name,
              'Ultimo Mant.': fDate(e.ultimoMantenimiento),
              'Proximo Mant.': fDate(e.proximoMantenimiento),
            }
        ],
      );
    } catch (_) {
      if (mounted) showToast(context, 'No se pudo generar el PDF', error: true);
    }
  }

  Future<void> _nuevo() async {
    final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const EquipoFormScreen()));
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final canManage = Session.instance.user!.isIngeniero;
    final all = _equipos ?? [];
    int count(EstadoEquipo e) => all.where((x) => x.estado == e).length;
    final list = _filtered;

    return AppBackground(
      child: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
            sliver: SliverToBoxAdapter(
              child: Column(children: [
                TopBar(back: false, actions: [
                  CircleIconButton(
                    icon: Icons.file_download_outlined,
                    tooltip: 'Exportar PDF',
                    onPressed: _equipos == null ? null : _export,
                  ),
                  if (canManage)
                    CircleIconButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Registrar equipo',
                      filled: true,
                      onPressed: _nuevo,
                    ),
                ]),
                const LargeTitle('Equipos'),
                SearchField(
                  controller: _searchCtrl,
                  hint: 'Nombre, marca o serie',
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 12),
                Segmented<EstadoEquipo?>(
                  value: _estado,
                  onChanged: (v) => setState(() => _estado = v),
                  options: [
                    (null, 'Todos · ${all.length}'),
                    (EstadoEquipo.activo, 'Activos · ${count(EstadoEquipo.activo)}'),
                    (EstadoEquipo.mantenimiento,
                        'Mant. · ${count(EstadoEquipo.mantenimiento)}'),
                    (EstadoEquipo.inactivo,
                        'Inactivos · ${count(EstadoEquipo.inactivo)}'),
                  ],
                ),
                const SizedBox(height: 14),
              ]),
            ),
          ),
          if (_error != null && _equipos == null)
            SliverToBoxAdapter(
                child: ErrorState(message: _error!, onRetry: _load))
          else if (_equipos == null)
            const SliverToBoxAdapter(child: SkeletonList(rows: 5))
          else if (list.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                artName: 'monitor',
                title: 'No se encontraron equipos',
                actionLabel:
                    _search.isNotEmpty || _estado != null ? 'Quitar filtros' : null,
                onAction: () {
                  _searchCtrl.clear();
                  setState(() {
                    _search = '';
                    _estado = null;
                  });
                },
              ),
            )
          else
            SliverList.separated(
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => EquipoCard(
                equipo: list[i],
                onTap: () async {
                  final changed = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                          builder: (_) =>
                              EquipoDetalleScreen(equipoId: list[i].id)));
                  if (changed == true) _load();
                },
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: navBarSpace)),
        ]),
      ),
    );
  }
}

class EquipoCard extends StatelessWidget {
  const EquipoCard({super.key, required this.equipo, this.onTap});
  final Equipo equipo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CardBox(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(children: [
        Hero(
            tag: 'art-${equipo.id}',
            child: EquipoArt(equipo.nombre, size: 64)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(equipo.nombre, style: context.t.titleMedium),
              const SizedBox(height: 2),
              Text('${equipo.serie} · ${equipo.area}',
                  style: context.t.bodyMedium),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                if (equipo.estado != EstadoEquipo.activo)
                  EstadoPill(equipo.estado)
                else
                  DueBadge(equipo),
                CriticidadPill(equipo.criticidad, short: true),
              ]),
            ],
          ),
        ),
      ]),
    );
  }
}
