import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// Layered warm gradient background with soft glows, arcs and fine rings.
///
/// Used behind hero sections on the home dashboard, auth screens, splash and
/// onboarding to give the dark surfaces depth without the old blue aurora.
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
    final accentColor = accent ?? const Color(0xFFFF8A5C);

    // Warm glow in the upper right corner.
    _glow(
      canvas,
      Offset(w * 0.96, h * 0.08),
      w * 0.66,
      accentColor.withValues(alpha: 0.30),
    );
    // Soft cream light across the top left.
    _glow(
      canvas,
      Offset(w * 0.06, -h * 0.04),
      w * 0.62,
      Colors.white.withValues(alpha: 0.10),
    );
    // Deep grounding shade in the lower right.
    _glow(
      canvas,
      Offset(w * 0.90, h * 1.06),
      w * 0.72,
      const Color(0xFF0A0908).withValues(alpha: 0.35),
    );

    // Thin sweeping arc across the lower area.
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = Colors.white.withValues(alpha: 0.08);
    canvas.drawCircle(Offset(w * 0.5, h * 1.25), w * 0.78, arc);
    canvas.drawCircle(
      Offset(w * 0.5, h * 1.32),
      w * 0.58,
      arc..color = Colors.white.withValues(alpha: 0.06),
    );

    // Concentric rings in the top right.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.10);
    canvas.drawCircle(Offset(w * 0.92, h * 0.02), w * 0.26, ring);
    canvas.drawCircle(Offset(w * 0.92, h * 0.02), w * 0.38, ring);

    // A few muted specks.
    final speck = Paint()..color = Colors.white.withValues(alpha: 0.18);
    canvas.drawCircle(Offset(w * 0.70, h * 0.20), 1.8, speck);
    canvas.drawCircle(Offset(w * 0.26, h * 0.16), 1.4, speck);
    canvas.drawCircle(Offset(w * 0.16, h * 0.54), 2.0, speck);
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
