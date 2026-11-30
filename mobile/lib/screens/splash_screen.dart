import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// 01 · Splash
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.splashGradient),
          child: SafeArea(
            child: Column(children: [
              const Spacer(),
              Text('BiomedicTrack',
                  style: context.t.headlineLarge?.copyWith(
                      color: Colors.white, fontSize: 40, letterSpacing: -1.2)),
              const SizedBox(height: 18),
              SizedBox(
                width: 250,
                height: 44,
                child: CustomPaint(painter: _PulsePainter()),
              ),
              const SizedBox(height: 18),
              Text('Equipos biomédicos al día',
                  style: context.t.bodyLarge
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.9))),
              const Spacer(),
              Text('Hospital E.S.E Juan Pablo II',
                  style: context.t.labelMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85))),
              const SizedBox(height: 24),
            ]),
          ),
        ),
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final h = size.height, w = size.width, mid = h * 0.6;
    final path = Path()
      ..moveTo(0, mid)
      ..lineTo(w * 0.34, mid)
      ..lineTo(w * 0.40, 0)
      ..lineTo(w * 0.47, h)
      ..lineTo(w * 0.53, mid * 0.75)
      ..lineTo(w * 0.66, mid * 0.75)
      ..lineTo(w * 0.71, mid * 0.35)
      ..lineTo(w * 0.76, mid)
      ..lineTo(w, mid);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
