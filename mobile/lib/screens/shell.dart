import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';
import 'alertas_screen.dart';
import 'equipos/equipos_screen.dart';
import 'inicio_screen.dart';
import 'mas_screen.dart';
import 'scanner_screen.dart';

/// App (shell): barra de pestañas flotante con 5 destinos.
class AppShell extends StatefulWidget {
  const AppShell({super.key});
  static AppShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<AppShellState>();
  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  int _index = 0;
  // Cambiar la key fuerza la recarga de la pestaña al volver a ella.
  final _reload = [0, 0, 0, 0];

  @override
  void initState() {
    super.initState();
    Api.getAlertas().ignore(); // badge inicial
  }

  void goTo(int tab) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_index == tab) {
        _reload[tab]++;
      } else {
        _index = tab;
        _reload[tab]++;
      }
    });
  }

  void openScanner() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) => const ScannerScreen(),
      transitionsBuilder: (_, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
            scale: Tween(begin: 1.04, end: 1.0)
                .animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
            child: child),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      InicioScreen(key: ValueKey('inicio${_reload[0]}')),
      EquiposScreen(key: ValueKey('equipos${_reload[1]}')),
      AlertasScreen(key: ValueKey('alertas${_reload[2]}')),
      MasScreen(key: ValueKey('mas${_reload[3]}')),
    ];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: _FloatingNav(
        index: _index,
        onTap: goTo,
        onScan: openScanner,
      ),
    );
  }
}

class _FloatingNav extends StatelessWidget {
  const _FloatingNav(
      {required this.index, required this.onTap, required this.onScan});
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bottom = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottom > 0 ? bottom : 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: c.card.withValues(alpha: dark ? 0.78 : 0.86),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(
                  color: dark
                      ? c.divider
                      : Colors.white.withValues(alpha: 0.7)),
            ),
            child: Row(children: [
              _NavItem(
                  icon: Icons.home_outlined,
                  label: 'Inicio',
                  selected: index == 0,
                  onTap: () => onTap(0)),
              _NavItem(
                  icon: Icons.view_in_ar_outlined,
                  label: 'Equipos',
                  selected: index == 1,
                  onTap: () => onTap(1)),
              Expanded(
                child: Center(
                  child: Semantics(
                    button: true,
                    label: 'Escanear QR',
                    child: GestureDetector(
                      onTap: onScan,
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.primaryGradient,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF2F6FED)
                                  .withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.qr_code_scanner_rounded,
                            color: Colors.white, size: 28),
                      ),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<int>(
                valueListenable: unreadAlerts,
                builder: (_, n, _) => _NavItem(
                  icon: Icons.notifications_none_rounded,
                  label: 'Alertas',
                  selected: index == 2,
                  badge: n,
                  onTap: () => onTap(2),
                ),
              ),
              _NavItem(
                  icon: Icons.grid_view_rounded,
                  label: 'Más',
                  selected: index == 3,
                  onTap: () => onTap(3)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = selected ? c.tintText : c.text2;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: badge > 0 ? '$label, $badge sin leer' : label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            decoration: BoxDecoration(
              color: selected ? c.tintSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Stack(clipBehavior: Clip.none, children: [
                Icon(icon, color: color, size: 25),
                if (badge > 0)
                  Positioned(
                    right: -9,
                    top: -6,
                    child: Container(
                      constraints:
                          const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5322D),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: c.card, width: 1.5),
                      ),
                      child: Text(badge > 99 ? '99+' : '$badge',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
              ]),
              const SizedBox(height: 3),
              Text(label,
                  maxLines: 1,
                  style: context.t.labelMedium?.copyWith(
                      color: color,
                      fontSize: 11,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Espacio inferior para que el contenido no quede debajo de la barra.
const navBarSpace = 110.0;
