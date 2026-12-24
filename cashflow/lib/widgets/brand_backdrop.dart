import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Layered gradient background with soft glows, rings and a gentle wave.
///
/// Used behind hero sections on the home dashboard, auth screens, splash and
/// onboarding to recreate the depth of the reference designs.
class HeroBackdrop extends StatelessWidget {
  const HeroBackdrop({
    super.key,
    this.gradient = AppColors.heroGradient,
    this.borderRadius,
    this.child,
    this.accent,
  });

  final Gradient gradient;
  final BorderRadius? borderRadius;
  final Widget? child;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: gradient),
        child: CustomPaint(
          painter: _AuroraPainter(accent: accent),
          child: child ?? const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({this.accent});

  final Color? accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    final accentColor = accent ?? const Color(0xFFFFB6E5);

    _glow(
      canvas,
      Offset(w * 0.10, h * 0.02),
      w * 0.72,
      Colors.white.withValues(alpha: 0.22),
    );
    _glow(
      canvas,
      Offset(w * 0.98, h * 0.06),
      w * 0.58,
      accentColor.withValues(alpha: 0.22),
    );
    _glow(
      canvas,
      Offset(w * 0.92, h * 1.02),
      w * 0.72,
      const Color(0xFF2A1DB5).withValues(alpha: 0.42),
    );

    // Soft wave across the lower third.
    final wave = Path()
      ..moveTo(0, h * 0.68)
      ..quadraticBezierTo(w * 0.32, h * 0.50, w * 0.66, h * 0.72)
      ..quadraticBezierTo(w * 0.86, h * 0.85, w, h * 0.72)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave,
      Paint()..color = Colors.white.withValues(alpha: 0.055),
    );

    // Delicate outline rings.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.11);
    canvas.drawCircle(Offset(w * 0.88, -h * 0.06), w * 0.30, ring);
    canvas.drawCircle(Offset(w * 0.02, h * 0.34), w * 0.16, ring);

    // Scattered specks.
    final speck = Paint()..color = Colors.white.withValues(alpha: 0.22);
    canvas.drawCircle(Offset(w * 0.70, h * 0.20), 2.0, speck);
    canvas.drawCircle(Offset(w * 0.26, h * 0.16), 1.6, speck);
    canvas.drawCircle(Offset(w * 0.56, h * 0.10), 1.2, speck);
    canvas.drawCircle(Offset(w * 0.16, h * 0.54), 2.2, speck);
  }

  void _glow(Canvas canvas, Offset center, double radius, Color color) {
    if (radius <= 0) return;
    final paint = Paint()
      ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) {
    return oldDelegate.accent != accent;
  }
}
