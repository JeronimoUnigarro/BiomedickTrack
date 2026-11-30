import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/qr.dart';
import '../widgets/common.dart';
import 'equipos/equipo_detalle_screen.dart';
import 'mantenimientos/mantenimiento_form_screen.dart';

/// 07 · Escanear QR — misma lógica que EscanearQR.tsx (cámara + ingreso
/// manual de URL, UUID o código QR-001).
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});
  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

enum _SheetAction { again, manual, detail, register }

class _ScannerScreenState extends State<ScannerScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || _busy) return;
    HapticFeedback.mediumImpact();
    await _resolve(raw, fromCamera: true);
  }

  Future<void> _resolve(String raw, {bool fromCamera = false}) async {
    setState(() => _busy = true);
    if (fromCamera) await _controller.stop();
    Equipo? equipo;
    String? error;
    try {
      equipo = await resolveEquipo(raw);
    } on ApiException catch (e) {
      error = e.message;
    }
    if (!mounted) return;

    _SheetAction? action;
    if (error != null) {
      showToast(context, 'No se pudo consultar el equipo', error: true);
      action = _SheetAction.again;
    } else if (equipo == null) {
      action = await showModalBottomSheet<_SheetAction>(
          context: context, builder: (_) => const _NotFoundSheet());
    } else {
      action = await showModalBottomSheet<_SheetAction>(
        context: context,
        isScrollControlled: true,
        builder: (_) => _FoundSheet(equipo: equipo!),
      );
    }
    if (!mounted) return;

    switch (action) {
      case _SheetAction.detail:
        await Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => EquipoDetalleScreen(equipoId: equipo!.id)));
        return;
      case _SheetAction.register:
        final equipos = await Api.getEquipos().catchError((_) => <Equipo>[]);
        if (!mounted) return;
        await MantenimientoFormScreen.open(context,
            equipos: equipos, equipo: equipo);
        break;
      case _SheetAction.manual:
        setState(() => _busy = false);
        await _manual();
        return;
      case _SheetAction.again:
      case null:
        break;
    }
    setState(() => _busy = false);
    if (fromCamera || !_controller.value.isRunning) {
      await _controller.start().catchError((_) {});
    }
  }

  Future<void> _manual() async {
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _ManualSheet(),
    );
    if (value != null && value.trim().isNotEmpty && mounted) {
      await _controller.stop();
      await _resolve(value, fromCamera: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final frame = (size.width * 0.68).clamp(200.0, 320.0);
    final window = Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.42),
        width: frame,
        height: frame);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0F14),
        body: Stack(children: [
          Positioned.fill(
            child: MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error) => _CameraError(
                error: error,
                onManual: _manual,
                onRetry: () => _controller.start().catchError((_) {}),
              ),
              overlayBuilder: (context, _) => _ScanOverlay(window: window),
            ),
          ),
          SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(children: [
                  _GlassCircle(
                    icon: Icons.close_rounded,
                    tooltip: 'Cerrar',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text('Escanear equipo',
                        textAlign: TextAlign.center,
                        style: context.t.titleMedium
                            ?.copyWith(color: Colors.white, fontSize: 17)),
                  ),
                  const SizedBox(width: 44),
                ]),
              ),
              const SizedBox(height: 20),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(22),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.25)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.qr_code_2_rounded,
                      color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text('Apunta al código del equipo',
                      style: context.t.labelLarge
                          ?.copyWith(color: Colors.white)),
                ]),
              ),
              const Spacer(),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(bottom: 24),
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(40),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.2)),
                ),
                child: _GlassCircle(
                  icon: Icons.keyboard_alt_outlined,
                  tooltip: 'Escribir código',
                  size: 56,
                  onTap: _busy ? null : _manual,
                ),
              ),
              const SizedBox(height: 10),
              Text('Escribir código',
                  style: context.t.bodyMedium
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.8))),
              const SizedBox(height: 24),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle(
      {required this.icon, required this.onTap, this.tooltip, this.size = 44});
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip ?? '',
        child: Material(
          color: Colors.white.withValues(alpha: 0.14),
          shape: CircleBorder(
              side: BorderSide(color: Colors.white.withValues(alpha: 0.25))),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
                width: size,
                height: size,
                child: Icon(icon, color: Colors.white, size: size * 0.48)),
          ),
        ),
      );
}

class _ScanOverlay extends StatefulWidget {
  const _ScanOverlay({required this.window});
  final Rect window;
  @override
  State<_ScanOverlay> createState() => _ScanOverlayState();
}

class _ScanOverlayState extends State<_ScanOverlay>
    with SingleTickerProviderStateMixin {
  late final _line = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return AnimatedBuilder(
      animation: _line,
      builder: (_, _) => CustomPaint(
        size: Size.infinite,
        painter: _OverlayPainter(widget.window, reduce ? 0.5 : _line.value),
      ),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter(this.window, this.t);
  final Rect window;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(window, const Radius.circular(28));
    canvas.drawPath(
      Path.combine(PathOperation.difference,
          Path()..addRect(Offset.zero & size), Path()..addRRect(rr)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    const l = 48.0, r = 28.0;
    final w = window;
    // Cada esquina: tramo recto → curva en el vértice → tramo recto.
    // dx/dy indican hacia dónde se alejan los tramos desde el vértice.
    void corner(Offset v, double dx, double dy) {
      canvas.drawPath(
          Path()
            ..moveTo(v.dx, v.dy + dy * l)
            ..lineTo(v.dx, v.dy + dy * r)
            ..quadraticBezierTo(v.dx, v.dy, v.dx + dx * r, v.dy)
            ..lineTo(v.dx + dx * l, v.dy),
          p);
    }

    corner(w.topLeft, 1, 1);
    corner(w.topRight, -1, 1);
    corner(w.bottomRight, -1, -1);
    corner(w.bottomLeft, 1, -1);

    final y = w.top + 18 + (w.height - 36) * t;
    canvas.drawLine(
      Offset(w.left + 20, y),
      Offset(w.right - 20, y),
      Paint()
        ..strokeWidth = 3
        ..shader = const LinearGradient(colors: [
          Color(0x0019C2B8),
          Color(0xFF19C2B8),
          Color(0x0019C2B8),
        ]).createShader(Rect.fromLTWH(w.left, y, w.width, 3)),
    );
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter old) =>
      old.t != t || old.window != window;
}

// ------------------------------------------------------------------ Hojas

/// 08 · QR detectado (bottom sheet)
class _FoundSheet extends StatelessWidget {
  const _FoundSheet({required this.equipo});
  final Equipo equipo;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final e = equipo;
    final d = diasParaMantenimiento(e);
    final vencido = d != null && d < 0;
    final canManage = Session.instance.user!.isIngeniero;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                EquipoArt(e.nombre, size: 76),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.check_rounded, color: c.success, size: 16),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text('Código ${friendlyQrCode(e.id)} leído',
                              style: context.t.labelMedium
                                  ?.copyWith(color: c.success)),
                        ),
                      ]),
                      const SizedBox(height: 2),
                      Text(e.nombre, style: context.t.headlineSmall),
                      Text('${e.area} · ${e.ubicacion}',
                          style: context.t.bodyMedium),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 6, children: [
                EstadoPill(e.estado),
                CriticidadPill(e.criticidad),
              ]),
              const SizedBox(height: 14),
              if (e.proximoMantenimiento != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: vencido ? c.urgentSoft : c.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: vencido
                            ? c.urgent.withValues(alpha: 0.25)
                            : Colors.transparent),
                  ),
                  child: Row(children: [
                    IconTile(Icons.schedule_rounded,
                        fg: vencido ? c.urgent : c.tintText,
                        bg: vencido ? c.card : c.tintSoft,
                        size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vencido
                                ? 'Mantenimiento vencido hace ${-d} días'
                                : d == 0
                                    ? 'Mantenimiento programado para hoy'
                                    : 'Próximo mantenimiento en $d días',
                            style: context.t.titleMedium?.copyWith(
                                color: vencido ? c.urgent : c.ink),
                          ),
                          Text('Programado el ${fDate(e.proximoMantenimiento)}',
                              style: context.t.bodyMedium),
                        ],
                      ),
                    ),
                  ]),
                ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                    color: c.background,
                    borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  _Kv('Último mantenimiento', fDate(e.ultimoMantenimiento)),
                  const Divider(indent: 14),
                  _Kv('Responsable', e.responsable),
                ]),
              ),
              const SizedBox(height: 16),
              if (canManage) ...[
                GradientButton(
                  label: 'Registrar mantenimiento',
                  onPressed: () =>
                      Navigator.of(context).pop(_SheetAction.register),
                ),
                const SizedBox(height: 10),
              ],
              Row(children: [
                Expanded(
                  child: SoftButton(
                    label: 'Ver hoja de vida',
                    onPressed: () =>
                        Navigator.of(context).pop(_SheetAction.detail),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SoftButton(
                    label: 'Escanear otro',
                    tone: SoftTone.neutral,
                    onPressed: () =>
                        Navigator.of(context).pop(_SheetAction.again),
                  ),
                ),
              ]),
            ]),
      ),
    );
  }
}

class _Kv extends StatelessWidget {
  const _Kv(this.k, this.v);
  final String k;
  final String v;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Expanded(child: Text(k, style: context.t.bodyMedium)),
          Text(v, style: context.t.titleMedium?.copyWith(fontSize: 15)),
        ]),
      );
}

class _NotFoundSheet extends StatelessWidget {
  const _NotFoundSheet();
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                IconTile(Icons.qr_code_2_rounded,
                    fg: c.warning, bg: c.warningSoft, size: 42),
                const SizedBox(width: 12),
                Text('Código no reconocido', style: context.t.titleLarge),
              ]),
              const SizedBox(height: 10),
              Text(
                  'El QR no corresponde a un equipo valido. Revisa la etiqueta o escribe el código.',
                  style: context.t.bodyLarge?.copyWith(color: c.text2)),
              const SizedBox(height: 18),
              GradientButton(
                label: 'Intentar de nuevo',
                onPressed: () => Navigator.of(context).pop(_SheetAction.again),
              ),
              const SizedBox(height: 10),
              SoftButton(
                label: 'Escribir el código',
                onPressed: () => Navigator.of(context).pop(_SheetAction.manual),
              ),
            ]),
      ),
    );
  }
}

class _ManualSheet extends StatefulWidget {
  const _ManualSheet();
  @override
  State<_ManualSheet> createState() => _ManualSheetState();
}

class _ManualSheetState extends State<_ManualSheet> {
  final _ctrl = TextEditingController();
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ingreso manual', style: context.t.titleLarge),
                const SizedBox(height: 4),
                Text('Pega la URL del QR o el identificador del equipo.',
                    style: context.t.bodyMedium),
                const SizedBox(height: 16),
                TextField(
                  controller: _ctrl,
                  autofocus: true,
                  autocorrect: false,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (v) => Navigator.of(context).pop(v),
                  decoration: InputDecoration(
                    hintText: 'URL, UUID o QR-001',
                    fillColor: c.background,
                    prefixIcon: Icon(Icons.qr_code_2_rounded, color: c.tint),
                  ),
                ),
                const SizedBox(height: 16),
                GradientButton(
                  label: 'Buscar equipo',
                  icon: Icons.search_rounded,
                  onPressed: () => Navigator.of(context).pop(_ctrl.text),
                ),
              ]),
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError(
      {required this.error, required this.onManual, required this.onRetry});
  final MobileScannerException error;
  final VoidCallback onManual;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.light;
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Theme(
      data: buildTheme(Brightness.light),
      child: Builder(builder: (context) {
        return AppBackground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
              child: Column(children: [
                const Spacer(),
                IconTile(Icons.no_photography_outlined,
                    fg: c.info, bg: c.infoSoft, size: 112),
                const SizedBox(height: 28),
                Text(
                    denied
                        ? 'Permite el uso de la cámara'
                        : 'No se pudo acceder a la camara',
                    textAlign: TextAlign.center,
                    style: context.t.headlineSmall),
                const SizedBox(height: 10),
                Text(
                    denied
                        ? 'BiomedicTrack la usa solo para leer el código QR del equipo. Puedes activarla en los ajustes del teléfono.'
                        : 'Revisa que ninguna otra app esté usando la cámara.',
                    textAlign: TextAlign.center,
                    style: context.t.bodyLarge?.copyWith(color: c.text2)),
                const Spacer(),
                GradientButton(label: 'Reintentar', onPressed: onRetry),
                const SizedBox(height: 10),
                SoftButton(label: 'Escribir el código', onPressed: onManual),
              ]),
            ),
          ),
        );
      }),
    );
  }
}
