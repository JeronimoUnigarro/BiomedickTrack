import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

// ---------------------------------------------------------------- Fondo

/// Fondo claro con los "blobs" de color difuminados del MVP.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ColoredBox(
      color: c.background,
      child: Stack(children: [
        Positioned(
          top: -140,
          left: -100,
          child: _Blob(color: c.blobA, size: 340),
        ),
        Positioned(
          top: -160,
          right: -120,
          child: _Blob(color: c.blobB, size: 320),
        ),
        Positioned.fill(child: child),
      ]),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      );
}

// ---------------------------------------------------------------- Encabezados

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.filled = false,
  });
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: filled ? c.ink : c.card.withValues(alpha: 0.85),
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon,
                size: 22, color: filled ? c.background : c.ink),
          ),
        ),
      ),
    );
  }
}

class BackCircle extends StatelessWidget {
  const BackCircle({super.key, this.icon = Icons.chevron_left_rounded});
  final IconData icon;
  @override
  Widget build(BuildContext context) => CircleIconButton(
        icon: icon,
        tooltip: 'Volver',
        onPressed: () => Navigator.of(context).maybePop(),
      );
}

/// Título grande estilo iOS ("Equipos", "Alertas"...).
class LargeTitle extends StatelessWidget {
  const LargeTitle(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.t.headlineLarge),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, style: context.t.bodyMedium),
            ],
          ],
        ),
      );
}

/// Barra superior: botón atrás (opcional) + acciones a la derecha.
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.back = true, this.actions = const []});
  final bool back;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: SizedBox(
          height: 48,
          child: Row(children: [
            if (back) const BackCircle(),
            const Spacer(),
            for (final a in actions) ...[const SizedBox(width: 10), a],
          ]),
        ),
      );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing, this.dotColor});
  final String text;
  final Widget? trailing;
  final Color? dotColor;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 20, 8),
        child: Row(children: [
          if (dotColor != null) ...[
            Container(
                width: 7,
                height: 7,
                decoration:
                    BoxDecoration(color: dotColor, shape: BoxShape.circle)),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(text,
                style: context.t.labelLarge?.copyWith(
                    color: dotColor ?? context.c.text2,
                    fontWeight: FontWeight.w600)),
          ),
          ?trailing,
        ]),
      );
}

// ---------------------------------------------------------------- Botones

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            if (enabled)
              BoxShadow(
                color: const Color(0xFF2F6FED).withValues(alpha: 0.28),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: enabled
                ? () {
                    HapticFeedback.lightImpact();
                    onPressed!();
                  }
                : null,
            child: SizedBox(
              height: 56,
              child: Center(
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white))
                    : Row(mainAxisSize: MainAxisSize.min, children: [
                        if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 22),
                          const SizedBox(width: 10),
                        ],
                        Flexible(
                          child: Text(label,
                              overflow: TextOverflow.ellipsis,
                              style: context.t.titleMedium?.copyWith(
                                  color: Colors.white, fontSize: 17)),
                        ),
                      ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum SoftTone { tint, neutral, danger, ink }

class SoftButton extends StatelessWidget {
  const SoftButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tone = SoftTone.tint,
    this.height = 52,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final SoftTone tone;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg) = switch (tone) {
      SoftTone.tint => (c.tintSoft, c.tintText),
      SoftTone.neutral => (c.neutralSoft, c.ink),
      SoftTone.danger => (c.urgentSoft, c.urgent),
      SoftTone.ink => (c.ink, c.background),
    };
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onPressed,
        child: SizedBox(
          height: height,
          child: Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(icon, color: fg, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: context.t.titleMedium?.copyWith(color: fg)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Píldoras

class Pill extends StatelessWidget {
  const Pill(this.text,
      {super.key, required this.fg, required this.bg, this.icon, this.dot = false});
  final String text;
  final Color fg;
  final Color bg;
  final IconData? icon;
  final bool dot;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(AppRadius.chip)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (dot) ...[
            Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(text,
              style: context.t.labelMedium
                  ?.copyWith(color: fg, fontWeight: FontWeight.w600)),
        ]),
      );
}

class EstadoPill extends StatelessWidget {
  const EstadoPill(this.estado, {super.key});
  final EstadoEquipo estado;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return switch (estado) {
      EstadoEquipo.activo => Pill('Activo',
          fg: c.success, bg: c.successSoft, icon: Icons.check_rounded),
      EstadoEquipo.mantenimiento => Pill('En mantenimiento',
          fg: c.warning, bg: c.warningSoft, icon: Icons.build_outlined),
      EstadoEquipo.inactivo => Pill('Inactivo',
          fg: c.urgent, bg: c.urgentSoft, icon: Icons.block_rounded),
    };
  }
}

({Color fg, Color bg}) criticidadColors(BuildContext context, Criticidad k) {
  final c = context.c;
  return switch (k) {
    Criticidad.alta => (fg: c.urgent, bg: c.urgentSoft),
    Criticidad.media => (fg: c.warning, bg: c.warningSoft),
    Criticidad.baja => (fg: c.info, bg: c.infoSoft),
  };
}

class CriticidadPill extends StatelessWidget {
  const CriticidadPill(this.criticidad, {super.key, this.short = false});
  final Criticidad criticidad;
  final bool short;
  @override
  Widget build(BuildContext context) {
    final k = criticidadColors(context, criticidad);
    return Pill(
      short ? capitalize(criticidad.name) : criticidadLabel(criticidad),
      fg: k.fg,
      bg: k.bg,
      icon: criticidad == Criticidad.alta && !short
          ? Icons.warning_amber_rounded
          : null,
    );
  }
}

/// Badge de próximo mantenimiento: "Vencido 3 d", "En 2 días" o "9 nov".
class DueBadge extends StatelessWidget {
  const DueBadge(this.equipo, {super.key});
  final Equipo equipo;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = diasParaMantenimiento(equipo);
    if (d == null) return const SizedBox.shrink();
    if (d < 0) {
      return Pill('Vencido ${-d} d', fg: c.urgent, bg: c.urgentSoft, dot: true);
    }
    if (d == 0) return Pill('Hoy', fg: c.warning, bg: c.warningSoft);
    if (d <= 7) {
      return Pill(d == 1 ? 'Mañana' : 'En $d días',
          fg: c.warning, bg: c.warningSoft);
    }
    return Pill(fDateShort(equipo.proximoMantenimiento!),
        fg: c.text2, bg: c.neutralSoft);
  }
}

// ---------------------------------------------------------------- Tarjetas

class CardBox extends StatelessWidget {
  const CardBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(horizontal: 20),
    this.color,
    this.borderColor,
    this.onTap,
  });
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: margin,
      child: Container(
        decoration: BoxDecoration(
          color: color ?? c.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: borderColor ?? (isDark ? c.divider : Colors.transparent)),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF0B1B2B).withValues(alpha: 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Grupo de filas separadas por divisores (estilo lista iOS).
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children, this.margin, this.color});
  final List<Widget> children;
  final EdgeInsets? margin;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        items.add(const Padding(
          padding: EdgeInsets.only(left: 16),
          child: Divider(),
        ));
      }
      items.add(children[i]);
    }
    return CardBox(
      padding: EdgeInsets.zero,
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 20),
      color: color,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(children: items),
      ),
    );
  }
}

class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.chevron = false,
    this.titleColor,
    this.bottom,
  });
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;
  final Color? titleColor;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            if (leading != null) ...[leading!, const SizedBox(width: 14)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      style: context.t.titleMedium
                          ?.copyWith(color: titleColor ?? c.ink)),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: context.t.bodyMedium),
                  ],
                  if (bottom != null) ...[const SizedBox(height: 6), bottom!],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
            if (chevron)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(Icons.chevron_right_rounded, color: c.text2),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Icono dentro de un cuadrado con color suave (filas de menú, alertas...).
class IconTile extends StatelessWidget {
  const IconTile(this.icon,
      {super.key, required this.fg, required this.bg, this.size = 40});
  final IconData icon;
  final Color fg;
  final Color bg;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(size * 0.3)),
        child: Icon(icon, color: fg, size: size * 0.5),
      );
}

class Avatar extends StatelessWidget {
  const Avatar(this.text, {super.key, this.size = 44, this.ring = false});
  final String text;
  final double size;
  final bool ring;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final palette = [
      (c.tintSoft, c.tintText),
      (c.infoSoft, c.info),
      (c.warningSoft, c.warning),
      (c.successSoft, c.success),
    ];
    final p = palette[text.codeUnits.fold<int>(0, (a, b) => a + b) % palette.length];
    final inner = Container(
      width: ring ? size - 6 : size,
      height: ring ? size - 6 : size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: ring ? c.card : p.$1, shape: BoxShape.circle),
      child: Text(text,
          style: context.t.labelLarge?.copyWith(
              color: ring ? c.ink : p.$2, fontSize: size * 0.32)),
    );
    if (!ring) return inner;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient, shape: BoxShape.circle),
      child: inner,
    );
  }
}

// ---------------------------------------------------------------- Ilustración

enum EquipoTipoArte { desfibrilador, ventilador, bomba, electrocardiografo, monitor }

EquipoTipoArte arteFor(String nombre) {
  final n = nombre.toLowerCase();
  if (n.contains('desfibril')) return EquipoTipoArte.desfibrilador;
  if (n.contains('ventilador') || n.contains('anestesia')) {
    return EquipoTipoArte.ventilador;
  }
  if (n.contains('bomba') || n.contains('infus')) return EquipoTipoArte.bomba;
  if (n.contains('electrocardi') || n.contains('ecg') || n.contains('ekg')) {
    return EquipoTipoArte.electrocardiografo;
  }
  return EquipoTipoArte.monitor;
}

class EquipoArt extends StatelessWidget {
  const EquipoArt(this.nombre, {super.key, this.size = 56, this.plain = false});
  final String nombre;
  final double size;
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final tipo = arteFor(nombre);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = switch (tipo) {
      EquipoTipoArte.desfibrilador =>
        dark ? const Color(0xFF221D3A) : const Color(0xFFEEEAFB),
      EquipoTipoArte.ventilador =>
        dark ? const Color(0xFF1E1F3A) : const Color(0xFFECEBFB),
      EquipoTipoArte.bomba =>
        dark ? const Color(0xFF122B22) : const Color(0xFFE3F4EE),
      EquipoTipoArte.electrocardiografo =>
        dark ? const Color(0xFF331B1B) : const Color(0xFFFDECEA),
      EquipoTipoArte.monitor =>
        dark ? const Color(0xFF16233D) : const Color(0xFFE6F0FB),
    };
    final svg = SvgPicture.asset('assets/equipos/${tipo.name}.svg',
        width: size * (plain ? 1 : 0.82), height: size * (plain ? 1 : 0.82));
    if (plain) return svg;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(size * 0.26)),
      child: svg,
    );
  }
}

// ---------------------------------------------------------------- Segmentado

class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.margin = const EdgeInsets.symmetric(horizontal: 20),
  });
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: margin,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
            color: c.field, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          for (final (v, label) in options)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(v);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: v == value ? c.card : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: v == value
                        ? [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 6,
                                offset: const Offset(0, 2))
                          ]
                        : null,
                  ),
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.t.labelLarge?.copyWith(
                          fontSize: 13,
                          fontWeight:
                              v == value ? FontWeight.w700 : FontWeight.w500)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Búsqueda

class SearchField extends StatelessWidget {
  const SearchField(
      {super.key, required this.hint, required this.onChanged, this.controller});
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(Icons.search_rounded, color: c.text2),
          fillColor: c.field,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: c.tint, width: 1.5)),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Estadísticas

class StatTile extends StatelessWidget {
  const StatTile(
      {super.key, required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
          color: c.card, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            if (color != null) ...[
              Container(
                  width: 7,
                  height: 7,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 5),
            ],
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.t.bodySmall),
            ),
          ]),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: context.t.headlineSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ],
      ),
    );
  }
}

class StatRow extends StatelessWidget {
  const StatRow(this.tiles, {super.key});
  final List<Widget> tiles;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: tiles[i]),
          ]
        ]),
      );
}

// ---------------------------------------------------------------- Estados

class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.rows = 4});
  final int rows;
  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
              color: c.field, borderRadius: BorderRadius.circular(8)),
        );
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_ctrl),
      child: CardBox(
        child: Column(children: [
          for (var i = 0; i < widget.rows; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                      color: c.field, borderRadius: BorderRadius.circular(14)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(160, 14),
                        const SizedBox(height: 8),
                        bar(100, 10),
                      ]),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.artName,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String? message;
  final IconData? icon;
  final String? artName;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (artName != null)
          Stack(clipBehavior: Clip.none, children: [
            EquipoArt(artName!, size: 120),
            Positioned(
              right: -6,
              bottom: -6,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                    color: c.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.background, width: 3)),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 18),
              ),
            ),
          ])
        else
          IconTile(icon ?? Icons.inbox_outlined,
              fg: c.info, bg: c.infoSoft, size: 96),
        const SizedBox(height: 24),
        Text(title,
            textAlign: TextAlign.center, style: context.t.titleLarge),
        if (message != null) ...[
          const SizedBox(height: 8),
          Text(message!,
              textAlign: TextAlign.center, style: context.t.bodyMedium),
        ],
        if (actionLabel != null) ...[
          const SizedBox(height: 20),
          SizedBox(
            width: 200,
            child: SoftButton(
                label: actionLabel!, onPressed: onAction, height: 46),
          ),
        ],
      ]),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.wifi_off_rounded,
        title: 'No se pudieron cargar los datos',
        message: message,
        actionLabel: 'Reintentar',
        onAction: onRetry,
      );
}

// ---------------------------------------------------------------- Diálogos

void showToast(BuildContext context, String message, {bool error = false}) {
  final c = context.c;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      content: Row(children: [
        Icon(error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            color: error ? c.urgent : const Color(0xFF3DD68C)),
        const SizedBox(width: 12),
        Expanded(
            child: Text(message,
                style: const TextStyle(color: Colors.white, fontSize: 14))),
      ]),
    ));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Eliminar',
}) async {
  final c = context.c;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: ctx.t.titleLarge),
      content: Text(message, style: ctx.t.bodyMedium),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: c.urgent),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok == true;
}

// ---------------------------------------------------------------- Formularios

/// Campo dentro de un GroupCard: etiqueta arriba y entrada sin borde.
class FieldRow extends StatelessWidget {
  const FieldRow({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.required = false,
    this.keyboardType,
    this.maxLines = 1,
    this.obscure = false,
    this.validator,
    this.inputFormatters,
    this.prefix,
  });
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool required;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool obscure;
  final String? Function(String?)? validator;
  final List<TextInputFormatter>? inputFormatters;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(required ? '$label *' : label,
              style: context.t.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            obscureText: obscure,
            inputFormatters: inputFormatters,
            style: context.t.bodyLarge,
            validator: validator ??
                (required
                    ? (v) => (v == null || v.trim().isEmpty)
                        ? 'Este campo es obligatorio'
                        : null
                    : null),
            decoration: InputDecoration(
              hintText: hint,
              prefixText: prefix,
              isDense: true,
              filled: false,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              errorStyle: TextStyle(color: c.urgent),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila "Etiqueta ........ valor >" que abre un selector.
class PickerRow extends StatelessWidget {
  const PickerRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.icon,
    this.iconBg,
    this.valueWidget,
  });
  final String label;
  final String value;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconBg;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          if (icon != null) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                  color: iconBg ?? c.tint,
                  borderRadius: BorderRadius.circular(9)),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(child: Text(label, style: context.t.bodyLarge)),
          valueWidget ??
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                    color: c.field, borderRadius: BorderRadius.circular(10)),
                child: Text(value,
                    style: context.t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()])),
              ),
        ]),
      ),
    );
  }
}

Future<T?> pickOption<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  T? selected,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Align(
                alignment: Alignment.centerLeft,
                child: Text(title, style: ctx.t.titleLarge)),
          ),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final (v, label) in options)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  title: Text(label, style: ctx.t.bodyLarge),
                  trailing: v == selected
                      ? Icon(Icons.check_rounded, color: ctx.c.tint)
                      : null,
                  onTap: () => Navigator.pop(ctx, v),
                ),
            ]),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    ),
  );
}

/// Bloque inferior fijo para la acción principal de una pantalla.
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.background.withValues(alpha: 0), c.background],
          stops: const [0, 0.35],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).padding.bottom + 12),
      child: child,
    );
  }
}
