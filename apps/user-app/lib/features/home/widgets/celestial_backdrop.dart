import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Atmospheric midnight-indigo starfield & subtle celestial nebula backdrop.
class CelestialBackdrop extends StatelessWidget {
  final Widget child;

  const CelestialBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(color: AppTheme.midnightBackground),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _StarfieldPainter(),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _StarfieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Soft top-right cosmic violet nebula glow
    final nebulaPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.75, -0.75),
        radius: 0.9,
        colors: [
          AppTheme.cosmicViolet.withValues(alpha: 0.14),
          AppTheme.midnightBackground.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, nebulaPaint);

    // Soft top-left warm gold ambient glow
    final goldGlowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.85, -0.55),
        radius: 0.75,
        colors: [
          AppTheme.goldAccent.withValues(alpha: 0.08),
          AppTheme.midnightBackground.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, goldGlowPaint);

    // Deterministic starfield (48 subtle stars)
    final rng = math.Random(42);
    final starPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 48; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * (size.height * 0.65);
      final radius = 0.6 + rng.nextDouble() * 1.1;
      final alpha = 0.12 + rng.nextDouble() * 0.35;
      starPaint.color = (i % 7 == 0 ? AppTheme.goldLight : AppTheme.textPrimary)
          .withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), radius, starPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
