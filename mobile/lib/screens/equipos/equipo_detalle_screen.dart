import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/models.dart';
import '../../services/api.dart';
import '../../services/session.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../utils/qr.dart';
import '../../widgets/common.dart';
import '../mantenimientos/mantenimiento_form_screen.dart';
import 'equipo_form_screen.dart';

/// 10 · Hoja de vida del equipo — mismo contenido que EquipoDetalle.tsx.
/// Devuelve `true` si el equipo cambió o se eliminó.
class EquipoDetalleScreen extends StatefulWidget {
  const EquipoDetalleScreen({super.key, required this.equipoId});
  final String equipoId;
  @override
  State<EquipoDetalleScreen> createState() => _EquipoDetalleScreenState();
}

enum _Tab { info, specs, mants, bitacora }

class _EquipoDetalleScreenState extends State<EquipoDetalleScreen> {
  Equipo? _equipo;
  List<Mantenimiento> _mants = [];
  List<Bitacora> _bitacoras = [];
  bool _loading = true;
  String? _error;
  _Tab _tab = _Tab.info;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([
        Api.getEquipo(widget.equipoId),
        Api.getMantenimientos(),
        Api.getBitacoras(),
      ]);
      if (!mounted) return;
      setState(() {
        _equipo = r[0] as Equipo;
        _mants = (r[1] as List<Mantenimiento>)
            .where((m) => m.equipoId == widget.equipoId)
            .toList();
        _bitacoras = (r[2] as List<Bitacora>)
            .where((b) => b.equipoId == widget.equipoId)
            .toList();
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.statusCode == 404 ? 'Equipo no encontrado' : e.message;
          _loading = false;
        });
      }
    }
  }

  void _close() => Navigator.of(context).pop(_changed);

  Future<void> _editar() async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => EquipoFormScreen(equipoId: widget.equipoId)));
    if (saved == true) {
      _changed = true;
      _load();
    }
  }

  Future<void> _eliminar() async {
    final ok = await confirmDialog(
      context,
      title: '¿Eliminar Equipo?',
      message:
          'Esta acción no se puede deshacer. ¿Estás seguro de que deseas eliminar este equipo?',
    );
    if (!ok || !mounted) return;
    try {
      await Api.deleteEquipo(widget.equipoId);
      if (!mounted) return;
      showToast(context, 'Equipo eliminado exitosamente');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  Future<void> _registrarMant() async {
    final equipos = await Api.getEquipos().catchError((_) => <Equipo>[]);
    if (!mounted) return;
    final saved = await MantenimientoFormScreen.open(context,
        equipos: equipos, equipo: _equipo);
    if (saved == true) {
      _changed = true;
      _load();
    }
  }

  void _showQr() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _QrSheet(equipo: _equipo!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final canManage = Session.instance.user!.isIngeniero;

    if (_loading || _equipo == null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _close();
        },
        child: Scaffold(
          body: AppBackground(
            child: SafeArea(
              child: Column(children: [
                const TopBar(),
                const SizedBox(height: 20),
                if (_loading)
                  const SkeletonList(rows: 4)
                else
                  EmptyState(
                    icon: Icons.search_off_rounded,
                    title: _error ?? 'Equipo no encontrado',
                    actionLabel: 'Volver a equipos',
                    onAction: _close,
                  ),
              ]),
            ),
          ),
        ),
      );
    }

    final e = _equipo!;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        body: Stack(children: [
          Container(
            height: 330,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.alphaBlend(c.blobB, c.background),
                  c.background,
                ],
              ),
            ),
          ),
          RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top,
                  bottom: canManage ? 120 : 40),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(children: [
                    CircleIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Volver',
                        onPressed: _close),
                    const Spacer(),
                    CircleIconButton(
                        icon: Icons.qr_code_2_rounded,
                        tooltip: 'Ver QR',
                        onPressed: _showQr),
                    if (canManage) ...[
                      const SizedBox(width: 10),
                      PopupMenuButton<String>(
                        tooltip: 'Más acciones',
                        position: PopupMenuPosition.under,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        onSelected: (v) => v == 'edit' ? _editar() : _eliminar(),
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                              value: 'edit',
                              child: ListTile(
                                  leading: Icon(Icons.edit_outlined),
                                  title: Text('Editar'))),
                          PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                  leading: Icon(Icons.delete_outline_rounded,
                                      color: c.urgent),
                                  title: Text('Eliminar',
                                      style: TextStyle(color: c.urgent)))),
                        ],
                        child: const IgnorePointer(
                          child: CircleIconButton(
                              icon: Icons.more_horiz_rounded, onPressed: null),
                        ),
                      ),
                    ],
                  ]),
                ),
                Center(
                  child: Hero(
                    tag: 'art-${e.id}',
                    child: EquipoArt(e.nombre, size: 190, plain: true),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.sheet)),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                  constraints: BoxConstraints(
                      minHeight: (MediaQuery.of(context).size.height - 260)
                          .clamp(0.0, double.infinity)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${e.serie} · ${e.area} · ${e.ubicacion}',
                          style: context.t.labelLarge
                              ?.copyWith(color: c.tintText)),
                      const SizedBox(height: 4),
                      Text(e.nombre, style: context.t.headlineMedium),
                      const SizedBox(height: 10),
                      Wrap(spacing: 8, runSpacing: 6, children: [
                        EstadoPill(e.estado),
                        CriticidadPill(e.criticidad),
                      ]),
                      const SizedBox(height: 16),
                      _ProximoCard(e),
                      const SizedBox(height: 16),
                      Segmented<_Tab>(
                        margin: EdgeInsets.zero,
                        value: _tab,
                        onChanged: (t) => setState(() => _tab = t),
                        options: const [
                          (_Tab.info, 'Info'),
                          (_Tab.specs, 'Especif.'),
                          (_Tab.mants, 'Mantenim.'),
                          (_Tab.bitacora, 'Bitácora'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: KeyedSubtree(
                          key: ValueKey(_tab),
                          child: switch (_tab) {
                            _Tab.info => _InfoTab(e),
                            _Tab.specs => _SpecsTab(e),
                            _Tab.mants => _MantsTab(_mants),
                            _Tab.bitacora => _BitacoraTab(_bitacoras),
                          },
                        ),
                      ),
                    ],
                  ),
                ),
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
                  icon: Icons.build_rounded,
                  onPressed: _registrarMant,
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _ProximoCard extends StatelessWidget {
  const _ProximoCard(this.e);
  final Equipo e;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = diasParaMantenimiento(e);
    final vencido = d != null && d < 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: vencido ? c.urgentSoft : c.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        IconTile(Icons.event_rounded,
            fg: vencido ? c.urgent : c.tintText,
            bg: vencido ? c.card : c.tintSoft,
            size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Próximo mantenimiento', style: context.t.bodySmall),
              Text(fDate(e.proximoMantenimiento),
                  style: context.t.titleMedium
                      ?.copyWith(color: vencido ? c.urgent : c.ink)),
            ],
          ),
        ),
        DueBadge(e),
      ]),
    );
  }
}

// ------------------------------------------------------------------ Pestañas

class _KV extends StatelessWidget {
  const _KV(this.k, this.v);
  final String k;
  final String v;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(k, style: context.t.bodyMedium)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(v.isEmpty ? 'N/A' : v,
                textAlign: TextAlign.right,
                style: context.t.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600, fontSize: 15)),
          ),
        ]),
      );
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.rows);
  final String title;
  final List<Widget> rows;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title,
              style: context.t.labelLarge?.copyWith(color: c.text2)),
        ),
        Container(
          decoration: BoxDecoration(
              color: c.background, borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0)
                const Padding(
                    padding: EdgeInsets.only(left: 14), child: Divider()),
              rows[i],
            ]
          ]),
        ),
      ]),
    );
  }
}

class _InfoTab extends StatelessWidget {
  const _InfoTab(this.e);
  final Equipo e;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Group('Información básica', [
        _KV('Nombre del equipo', e.nombre),
        _KV('Marca', e.marca),
        _KV('Modelo', e.modelo),
        _KV('Número de serie', e.serie),
      ]),
      _Group('Fabricante', [
        _KV('Fabricante', e.fabricante),
        _KV('País de origen', e.paisOrigen),
        _KV('Año de fabricación', '${e.anoFabricacion}'),
      ]),
      _Group('Adquisición', [
        _KV('Fecha de adquisición', fDate(e.fechaAdquisicion)),
        _KV('Costo de adquisición', '${fMoney(e.costoAdquisicion)} COP'),
        _KV('Proveedor', e.proveedor),
      ]),
      _Group('Ubicación y responsable', [
        _KV('Ubicación', e.ubicacion),
        _KV('Área', e.area),
        _KV('Responsable', e.responsable),
      ]),
      if (e.accesorios.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text('Accesorios',
              style: context.t.labelLarge?.copyWith(color: c.text2)),
        ),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final a in e.accesorios)
            Pill(a, fg: c.info, bg: c.infoSoft),
        ]),
        const SizedBox(height: 16),
      ],
      if (e.observaciones != null && e.observaciones!.isNotEmpty)
        _Group('Observaciones', [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(e.observaciones!, style: context.t.bodyLarge),
          ),
        ]),
    ]);
  }
}

class _SpecsTab extends StatelessWidget {
  const _SpecsTab(this.e);
  final Equipo e;
  @override
  Widget build(BuildContext context) {
    final s = e.especificaciones;
    const labels = {
      'voltaje': 'Voltaje',
      'frecuencia': 'Frecuencia',
      'potencia': 'Potencia',
      'dimensiones': 'Dimensiones',
      'peso': 'Peso',
    };
    final rows = [
      for (final k in labels.keys)
        if (s[k] != null) _KV(labels[k]!, s[k]!),
    ];
    if (rows.isEmpty && s['otros'] == null) {
      return const EmptyState(
          icon: Icons.tune_rounded,
          title: 'Sin especificaciones técnicas registradas');
    }
    return Column(children: [
      if (rows.isNotEmpty) _Group('Especificaciones técnicas', rows),
      if (s['otros'] != null)
        _Group('Otras especificaciones', [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(s['otros']!, style: context.t.bodyLarge),
          ),
        ]),
    ]);
  }
}

class _MantsTab extends StatelessWidget {
  const _MantsTab(this.mants);
  final List<Mantenimiento> mants;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (mants.isEmpty) {
      return const EmptyState(
          icon: Icons.build_outlined,
          title: 'No hay mantenimientos registrados');
    }
    return Column(children: [
      for (final (i, m) in mants.indexed)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              width: 32,
              child: Column(children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: m.tipo == TipoMantenimiento.preventivo
                        ? const Color(0xFF3B82F6)
                        : const Color(0xFFF97316),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                      m.tipo == TipoMantenimiento.preventivo
                          ? Icons.check_rounded
                          : Icons.build_rounded,
                      color: Colors.white,
                      size: 16),
                ),
                if (i < mants.length - 1)
                  Expanded(child: Container(width: 2, color: c.divider)),
              ]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${tipoLabel(m.tipo)} · ${fDate(m.fecha)}',
                        style: context.t.titleMedium),
                    const SizedBox(height: 2),
                    Text(m.descripcion,
                        style: context.t.bodyLarge?.copyWith(fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(
                      [
                        'Técnico: ${m.tecnicoResponsable}',
                        if (m.duracion != null && m.duracion! > 0)
                          fHours(m.duracion!),
                        if (m.costo != null && m.costo! > 0) fMoney(m.costo),
                      ].join(' · '),
                      style: context.t.bodyMedium,
                    ),
                    if (m.observaciones != null &&
                        m.observaciones!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(m.observaciones!, style: context.t.bodyMedium),
                    ],
                    if (m.repuestos.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final r in m.repuestos)
                          Pill(r, fg: c.text2, bg: c.neutralSoft),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
          ]),
        ),
    ]);
  }
}

class _BitacoraTab extends StatelessWidget {
  const _BitacoraTab(this.items);
  final List<Bitacora> items;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (items.isEmpty) {
      return const EmptyState(
          icon: Icons.history_rounded,
          title: 'No hay registros en la bitácora');
    }
    return Column(children: [
      for (final b in items)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: c.background, borderRadius: BorderRadius.circular(16)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Avatar(initials(b.usuario), size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.accion, style: context.t.titleMedium),
                  Text('${b.usuario} · ${fDateTime(b.fecha)}',
                      style: context.t.bodySmall),
                  const SizedBox(height: 4),
                  Text(b.detalles, style: context.t.bodyMedium),
                  if (b.firmaDigital != null) ...[
                    const SizedBox(height: 6),
                    Pill('Firma: ${b.firmaDigital}',
                        fg: c.success, bg: c.successSoft, icon: Icons.lock_outline),
                  ],
                ],
              ),
            ),
          ]),
        ),
    ]);
  }
}

// ------------------------------------------------------------------ QR

class _QrSheet extends StatelessWidget {
  const _QrSheet({required this.equipo});
  final Equipo equipo;

  Future<void> _download(BuildContext context) async {
    try {
      const size = 768.0;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(const Rect.fromLTWH(0, 0, size, size),
          Paint()..color = Colors.white);
      canvas.translate(48, 48);
      QrPainter(
        data: qrValueFor(equipo),
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.H,
        eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.square, color: Colors.black),
        dataModuleStyle: const QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square, color: Colors.black),
      ).paint(canvas, const Size(size - 96, size - 96));
      final img = await recorder
          .endRecording()
          .toImage(size.toInt(), size.toInt());
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/QR-${equipo.serie}.png');
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        subject: 'QR ${equipo.nombre}',
      ));
      if (context.mounted) showToast(context, 'QR descargado exitosamente');
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'No se pudo generar el QR', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Código QR del equipo', style: context.t.titleLarge),
          const SizedBox(height: 4),
          Text(equipo.nombre, style: context.t.bodyMedium),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: QrImageView(
              data: qrValueFor(equipo),
              size: 220,
              errorCorrectionLevel: QrErrorCorrectLevel.H,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Pill(friendlyQrCode(equipo.id), fg: c.tintText, bg: c.tintSoft),
          const SizedBox(height: 10),
          Text('Escanea este código para acceder a la hoja de vida del equipo',
              textAlign: TextAlign.center, style: context.t.bodyMedium),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
              child: SoftButton(
                  label: 'Cerrar',
                  tone: SoftTone.neutral,
                  onPressed: () => Navigator.of(context).pop()),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SoftButton(
                  label: 'Descargar',
                  icon: Icons.file_download_outlined,
                  onPressed: () => _download(context)),
            ),
          ]),
        ]),
      ),
    );
  }
}
