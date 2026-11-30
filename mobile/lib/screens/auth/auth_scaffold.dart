import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Estructura común de Verificación, Restablecer y Registro.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.children,
    this.bottom,
    this.badge,
  });
  final List<Widget> children;
  final Widget? bottom;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(children: [
                const BackCircle(),
                if (badge != null) ...[const SizedBox(width: 10), badge!],
              ]),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: children,
                ),
              ),
            ),
            if (bottom != null) BottomAction(child: bottom!),
          ]),
        ),
      ),
    );
  }
}

class GradientIconTile extends StatelessWidget {
  const GradientIconTile(this.icon, {super.key});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(AppRadius.fab),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2F6FED).withValues(alpha: 0.3),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 32),
      );
}

class SuccessBlock extends StatelessWidget {
  const SuccessBlock({super.key, required this.title, required this.message});
  final String title;
  final Widget message;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(
        child: Column(children: [
          Container(
            width: 88,
            height: 88,
            decoration:
                BoxDecoration(color: c.successSoft, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, color: c.success, size: 44),
          ),
          const SizedBox(height: 20),
          Text(title, style: context.t.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          message,
        ]),
      ),
    );
  }
}
