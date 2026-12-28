import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A vector globe with soft clouds, glows and a glassy ocean, inspired by the
/// blue onboarding artwork in the visual references.
///
/// Everything is painted at runtime so the illustration stays sharp on every
/// screen density without adding image assets to the bundle.
class GlobeIllustration extends StatelessWidget {
  const GlobeIllustration({super.key, this.height = 220});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Center(
        child: AspectRatio(
          aspectRatio: 340 / 260,
          child: CustomPaint(painter: _GlobePainter()),
        ),
      ),
    );
  }
}

class _GlobePainter extends CustomPainter {
  static const _oceanTop = Color(0xFF7DDCFF);
  static const _oceanMid = Color(0xFF35A2FF);
  static const _oceanDeep = Color(0xFF1553E8);
  static const _leafLight = Color(0xFFC6F58C);
  static const _leafMid = Color(0xFF54D680);
  static const _leafDeep = Color(0xFF14996E);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 340;
    final sy = size.height / 260;
    canvas.save();
    canvas.scale(sx, sy);

    const center = Offset(170, 132);
    const radius = 96.0;

    _drawHalo(canvas, center, radius);
    _drawOrbit(canvas, center, radius);
    _drawShadow(canvas, center, radius);
    _drawGlobe(canvas, center, radius);
    _drawOrbitDots(canvas, center, radius);
    _drawClouds(canvas);
    _drawSparkles(canvas);

    canvas.restore();
  }

  void _drawHalo(Canvas canvas, Offset center, double radius) {
    final halo = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.30),
          const Color(0xFF9BD4FF).withValues(alpha: 0.18),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.55));
    canvas.drawCircle(center, radius * 1.55, halo);
  }

  void _drawOrbit(Canvas canvas, Offset center, double radius) {
    canvas.save();
    canvas.translate(center.dx, center.dy + 6);
    canvas.rotate(-0.22);
    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.20);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: radius * 3.25, height: radius * 0.96),
      orbit,
    );
    canvas.restore();
  }

  void _drawShadow(Canvas canvas, Offset center, double radius) {
    final shadow = Paint()
      ..color = const Color(0xFF091B66).withValues(alpha: 0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + radius + 8),
        width: radius * 1.55,
        height: 22,
      ),
      shadow,
    );
  }

  void _drawGlobe(Canvas canvas, Offset center, double radius) {
    final circle = Rect.fromCircle(center: center, radius: radius);
    canvas.save();
    canvas.clipPath(Path()..addOval(circle));

    // Ocean.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_oceanTop, _oceanMid, _oceanDeep],
          stops: [0.0, 0.48, 1.0],
        ).createShader(circle),
    );

    // A soft sun glint in the upper left.
    canvas.drawCircle(
      Offset(center.dx - radius * 0.34, center.dy - radius * 0.42),
      radius * 0.72,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.30),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(circle),
    );

    // Stylised continents.
    final land = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_leafLight, _leafMid, _leafDeep],
      ).createShader(circle);
    final landShadow = Paint()..color = const Color(0xFF0A6B62).withValues(alpha: 0.22);

    final americas = _smoothClosed(const [
      Offset(116, 72),
      Offset(133, 64),
      Offset(146, 78),
      Offset(140, 96),
      Offset(131, 108),
      Offset(137, 127),
      Offset(130, 150),
      Offset(115, 158),
      Offset(105, 144),
      Offset(110, 124),
      Offset(99, 108),
      Offset(103, 88),
    ]);
    final greenland = _smoothClosed(const [
      Offset(153, 46),
      Offset(170, 43),
      Offset(178, 55),
      Offset(170, 68),
      Offset(155, 63),
    ]);
    final europe = _smoothClosed(const [
      Offset(176, 86),
      Offset(188, 76),
      Offset(203, 79),
      Offset(214, 88),
      Offset(207, 99),
      Offset(190, 103),
      Offset(177, 98),
    ]);
    final africa = _smoothClosed(const [
      Offset(183, 105),
      Offset(202, 99),
      Offset(216, 111),
      Offset(216, 128),
      Offset(228, 147),
      Offset(219, 170),
      Offset(201, 186),
      Offset(186, 170),
      Offset(181, 148),
      Offset(171, 128),
      Offset(176, 114),
    ]);
    final asia = _smoothClosed(const [
      Offset(213, 82),
      Offset(232, 72),
      Offset(253, 79),
      Offset(266, 97),
      Offset(256, 116),
      Offset(237, 123),
      Offset(224, 110),
      Offset(214, 96),
    ]);

    for (final path in [americas, greenland, europe, africa, asia]) {
      canvas.drawPath(path.shift(const Offset(2.5, 4)), landShadow);
      canvas.drawPath(path, land);
    }

    // Warm savanna highlight across northern Africa.
    final savanna = _smoothClosed(const [
      Offset(190, 102),
      Offset(204, 102),
      Offset(214, 114),
      Offset(208, 132),
      Offset(194, 135),
      Offset(181, 126),
      Offset(182, 111),
    ]);
    canvas.drawPath(
      savanna,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFFE680).withValues(alpha: 0.74),
            const Color(0xFFFFC857).withValues(alpha: 0.18),
          ],
        ).createShader(circle),
    );
    canvas.drawPath(
      savanna,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Glassy inner rim and lower-right depth.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.10),
            Colors.transparent,
            const Color(0xFF05145C).withValues(alpha: 0.42),
          ],
          stops: const [0.0, 0.56, 1.0],
        ).createShader(circle),
    );
    canvas.drawCircle(
      center,
      radius - 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.34),
    );

    // A soft curved highlight near the top edge.
    final highlight = Path()
      ..moveTo(center.dx - radius * 0.66, center.dy - radius * 0.42)
      ..quadraticBezierTo(
        center.dx - radius * 0.24,
        center.dy - radius * 0.86,
        center.dx + radius * 0.26,
        center.dy - radius * 0.80,
      );
    canvas.drawPath(
      highlight,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    canvas.restore();
  }

  void _drawOrbitDots(Canvas canvas, Offset center, double radius) {
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.75);
    canvas.drawCircle(
      Offset(center.dx - radius * 1.66, center.dy + 34),
      2.6,
      dot,
    );
    canvas.drawCircle(
      Offset(center.dx + radius * 1.62, center.dy - 24),
      2.1,
      dot..color = const Color(0xFFFFD66B),
    );
    canvas.drawCircle(
      Offset(center.dx + radius * 1.42, center.dy - 34),
      1.4,
      Paint()..color = Colors.white.withValues(alpha: 0.5),
    );
  }

  void _drawClouds(Canvas canvas) {
    _drawCloud(canvas, const Offset(264, 74), 0.92);
    _drawCloud(canvas, const Offset(78, 108), 0.70);
    _drawCloud(canvas, const Offset(244, 194), 0.58);
    _drawCloud(canvas, const Offset(92, 208), 0.44, opacity: 0.55);
  }

  void _drawCloud(
    Canvas canvas,
    Offset origin,
    double scale, {
    double opacity = 0.95,
  }) {
    final cloud = Path();
    void puff(Offset offset, double width, double height) {
      cloud.addOval(
        Rect.fromCenter(
          center: origin + offset * scale,
          width: width * scale,
          height: height * scale,
        ),
      );
    }

    puff(const Offset(0, 6), 78, 24);
    puff(const Offset(-20, -1), 34, 30);
    puff(const Offset(2, -9), 44, 40);
    puff(const Offset(24, 0), 30, 27);

    canvas.drawPath(
      cloud.shift(Offset(0, 5 * scale)),
      Paint()
        ..color = const Color(0xFF082071).withValues(alpha: 0.18 * opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * scale),
    );
    canvas.drawPath(
      cloud,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: opacity),
            const Color(0xFFD8EBFF).withValues(alpha: opacity),
          ],
        ).createShader(
          Rect.fromCenter(
            center: origin,
            width: 100 * scale,
            height: 58 * scale,
          ),
        ),
    );
  }

  void _drawSparkles(Canvas canvas) {
    _star(canvas, const Offset(42, 58), 7, Colors.white.withValues(alpha: 0.92));
    _star(canvas, const Offset(304, 44), 5.5, const Color(0xFFFFD66B));
    _star(canvas, const Offset(302, 178), 4.2, Colors.white.withValues(alpha: 0.8));
    _star(canvas, const Offset(32, 190), 4.6, Colors.white.withValues(alpha: 0.7));
    _star(canvas, const Offset(130, 28), 3.2, Colors.white.withValues(alpha: 0.7));

    final dot = Paint()..color = Colors.white.withValues(alpha: 0.55);
    canvas.drawCircle(const Offset(58, 30), 2.0, dot);
    canvas.drawCircle(const Offset(318, 102), 2.2, dot);
    canvas.drawCircle(const Offset(312, 220), 2.0, dot);
    canvas.drawCircle(const Offset(152, 238), 1.8, dot);
  }

  void _star(Canvas canvas, Offset center, double radius, Color color) {
    final inner = radius * 0.32;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final r = i.isEven ? radius : inner;
      final point = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  /// Smooth closed shape through [points] using midpoint quadratics.
  Path _smoothClosed(List<Offset> points) {
    final path = Path();
    if (points.length < 3) return path;
    final firstMid = Offset(
      (points.first.dx + points.last.dx) / 2,
      (points.first.dy + points.last.dy) / 2,
    );
    path.moveTo(firstMid.dx, firstMid.dy);
    for (var i = 0; i < points.length; i++) {
      final current = points[i];
      final next = points[(i + 1) % points.length];
      final mid = Offset(
        (current.dx + next.dx) / 2,
        (current.dy + next.dy) / 2,
      );
      path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _GlobePainter oldDelegate) => false;
}
