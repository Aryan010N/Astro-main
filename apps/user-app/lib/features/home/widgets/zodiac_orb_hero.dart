import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Glowing zodiac-wheel & orbital sun hero card driving the free-tools funnel.
class ZodiacOrbHero extends StatelessWidget {
  final String greetingTitle;
  final VoidCallback onExploreFreeTools;

  const ZodiacOrbHero({
    super.key,
    required this.greetingTitle,
    required this.onExploreFreeTools,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        gradient: AppDecorations.heroGradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppTheme.goldAccent.withValues(alpha: 0.32),
          width: 1,
        ),
        boxShadow: AppDecorations.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Stack(
          children: [
            // Glowing Zodiac Wheel motif on the right
            Positioned(
              right: -28,
              top: -22,
              child: IgnorePointer(
                child: SizedBox(
                  width: 156,
                  height: 156,
                  child: CustomPaint(painter: _ZodiacOrbPainter()),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.goldAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: AppTheme.goldAccent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      'CELESTIAL SANCTUARY',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppTheme.goldLight,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(
                      greetingTitle,
                      style: textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 270),
                    child: Text(
                      'Check your daily horoscope, Kundli, or match compatibility before connecting live.',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppDecorations.goldCtaGradient,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: AppDecorations.goldGlowShadow,
                    ),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: AppTheme.midnightBackground,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: 12,
                        ),
                      ),
                      onPressed: onExploreFreeTools,
                      icon: const Icon(Icons.auto_awesome, size: 18),
                      label: const Text('Explore Free Horoscope & Kundli'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZodiacOrbPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Outer ambient gold orb glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.goldAccent.withValues(alpha: 0.28),
          AppTheme.cosmicViolet.withValues(alpha: 0.12),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.5));
    canvas.drawCircle(center, size.width * 0.5, glowPaint);

    // Concentric orbital rings
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = AppTheme.goldLight.withValues(alpha: 0.28);
    canvas.drawCircle(center, size.width * 0.42, ringPaint);
    canvas.drawCircle(center, size.width * 0.30, ringPaint);

    // 12 zodiac house ticks
    final tickPaint = Paint()
      ..strokeWidth = 1.2
      ..color = AppTheme.goldLight.withValues(alpha: 0.42);
    for (int i = 0; i < 12; i++) {
      final angle = (i * math.pi) / 6;
      final p1 = Offset(
        center.dx + math.cos(angle) * (size.width * 0.30),
        center.dy + math.sin(angle) * (size.width * 0.30),
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * (size.width * 0.42),
        center.dy + math.sin(angle) * (size.width * 0.42),
      );
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Glowing inner celestial core
    final corePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.goldLight.withValues(alpha: 0.9),
          AppTheme.goldAccent.withValues(alpha: 0.35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.14));
    canvas.drawCircle(center, size.width * 0.14, corePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
