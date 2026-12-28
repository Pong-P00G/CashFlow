import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A lightweight vector finance illustration used on auth, splash and
/// onboarding screens. Everything is drawn with a [CustomPainter], so it stays
/// crisp at any size and needs no bundled image assets.
class BrandIllustration extends StatelessWidget {
  const BrandIllustration({super.key, this.height = 168});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Center(
        child: AspectRatio(
          aspectRatio: 300 / 180,
          child: CustomPaint(painter: _BrandIllustrationPainter()),
        ),
      ),
    );
  }
}

class _BrandIllustrationPainter extends CustomPainter {
  static const _ink = Color(0xFF1B1750);
  static const _violet = Color(0xFF6C5CF6);
  static const _blue = Color(0xFF3F7CFF);
  static const _sky = Color(0xFF62C8FF);
  static const _mint = Color(0xFF3ED3A6);
  static const _green = Color(0xFF1FB885);
  static const _coral = Color(0xFFFF6B4A);
  static const _amber = Color(0xFFF6A723);
  static const _amberLight = Color(0xFFFFD66B);
  static const _amberDeep = Color(0xFF7A4500);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 300;
    final sy = size.height / 180;
    canvas.save();
    canvas.scale(sx, sy);

    _drawBackdrop(canvas);
    _drawReceipt(canvas);
    _drawChartCard(canvas);
    _drawPhone(canvas);
    _drawCoin(canvas, const Offset(253, 46), 21, 21);
    _drawCoin(canvas, const Offset(279, 88), 9.5, 9.5);
    _drawPlants(canvas);
    _drawSparkles(canvas);

    canvas.restore();
  }

  void _drawBackdrop(Canvas canvas) {
    // Halo behind the phone.
    final halo = Paint()
      ..shader =
          const RadialGradient(colors: [Color(0x4DFFFFFF), Color(0x00FFFFFF)])
              .createShader(
                Rect.fromCircle(center: const Offset(150, 96), radius: 92),
              );
    canvas.drawCircle(const Offset(150, 96), 92, halo);

    // Subtle dotted arc.
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.28);
    for (var i = 0; i < 9; i++) {
      final angle = -0.9 + i * 0.19;
      final point = Offset(
        150 + math.cos(angle) * 116,
        104 + math.sin(angle) * 78,
      );
      canvas.drawCircle(point, i.isEven ? 1.7 : 1.2, dot);
    }

    // Soft ground shadow.
    final ground = Paint()
      ..color = const Color(0x331A1366)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawOval(const Rect.fromLTWH(46, 154, 214, 16), ground);
  }

  void _drawReceipt(Canvas canvas) {
    canvas.save();
    canvas.translate(230, 98);
    canvas.rotate(0.16);

    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-36, -46, 70, 92),
      const Radius.circular(9),
    );
    _softShadow(canvas, rect, dy: 5, blur: 7);

    // Slightly wavy bottom edge is suggested by a second strip behind.
    final backStrip = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-33, -40, 66, 92),
      const Radius.circular(7),
    );
    canvas.drawRRect(backStrip, Paint()..color = const Color(0xFFE7E2FF));

    canvas.drawRRect(rect, Paint()..color = Colors.white);

    // Receipt rows.
    const rowColors = [_coral, _violet, _mint, _amber, _blue];
    for (var i = 0; i < 5; i++) {
      final y = -31.0 + i * 14.0;
      canvas.drawCircle(
        Offset(-24, y),
        2.6,
        Paint()..color = rowColors[i].withValues(alpha: 0.85),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-17, y - 1.8, i == 4 ? 20 : 29.0 - i * 2, 3.6),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFD8D3F2),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(16, y - 1.8, 10, 3.6),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFC5BEEA),
      );
    }

    canvas.restore();
  }

  void _drawChartCard(Canvas canvas) {
    final rrect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(12, 46, 82, 62),
      const Radius.circular(13),
    );
    _softShadow(canvas, rrect, dy: 5, blur: 7);
    canvas.drawRRect(rrect, Paint()..color = Colors.white);

    // Header.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(22, 56, 28, 4),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFC8C2EA),
    );
    canvas.drawCircle(
      const Offset(80, 58),
      3.2,
      Paint()..color = _mint.withValues(alpha: 0.9),
    );

    // Area fill + line.
    final line = Path()
      ..moveTo(22, 94)
      ..lineTo(35, 83)
      ..lineTo(48, 88)
      ..lineTo(62, 72)
      ..lineTo(76, 79)
      ..lineTo(85, 72);
    final area = Path.from(line)
      ..lineTo(85, 100)
      ..lineTo(22, 100)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _blue.withValues(alpha: 0.28),
            _blue.withValues(alpha: 0.02),
          ],
        ).createShader(const Rect.fromLTWH(22, 70, 63, 30)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = _blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (final point in const [Offset(62, 72), Offset(76, 79)]) {
      canvas.drawCircle(point, 3.2, Paint()..color = Colors.white);
      canvas.drawCircle(
        point,
        3.2,
        Paint()
          ..color = _blue
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Small badge floating on the corner.
    final badge = RRect.fromRectAndRadius(
      const Rect.fromLTWH(68, 38, 34, 18),
      const Radius.circular(9),
    );
    canvas.drawRRect(badge, Paint()..color = _mint);
    final arrow = Path()
      ..moveTo(78, 49)
      ..lineTo(86, 42)
      ..lineTo(92, 45);
    canvas.drawPath(
      arrow,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(const Offset(92, 45), 2, Paint()..color = Colors.white);
  }

  void _drawPhone(Canvas canvas) {
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(106, 24, 88, 132),
      const Radius.circular(19),
    );
    _softShadow(canvas, body, dy: 7, blur: 10);
    canvas.drawRRect(body, Paint()..color = const Color(0xFFFDFCFF));
    canvas.drawRRect(
      body,
      Paint()
        ..color = const Color(0xFFE8E4FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final screen = RRect.fromRectAndRadius(
      const Rect.fromLTWH(112, 30, 76, 120),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      screen,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7868FF), Color(0xFF4458F5)],
        ).createShader(const Rect.fromLTWH(112, 30, 76, 120)),
    );

    // Decorative circle on screen.
    canvas.drawCircle(
      const Offset(180, 42),
      20,
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );

    // Notch.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(141, 35, 18, 3.2),
        const Radius.circular(2),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );

    // Balance card inside screen.
    final balanceCard = RRect.fromRectAndRadius(
      const Rect.fromLTWH(119, 48, 62, 38),
      const Radius.circular(9),
    );
    canvas.drawRRect(
      balanceCard,
      Paint()..color = Colors.white.withValues(alpha: 0.96),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(126, 55, 22, 3.6),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFCBC5EE),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(126, 63, 38, 6),
        const Radius.circular(3),
      ),
      Paint()..color = _ink,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(126, 75, 24, 4.6),
        const Radius.circular(2.3),
      ),
      Paint()..color = _mint,
    );
    canvas.drawCircle(const Offset(168, 73), 5.5, Paint()..color = _violet);
    canvas.drawCircle(
      const Offset(168, 73),
      2.4,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );

    // Mini bars.
    const bars = [
      (Offset(121, 115), 9.0),
      (Offset(133, 107), 17.0),
      (Offset(145, 111), 13.0),
      (Offset(157, 101), 23.0),
      (Offset(169, 108), 16.0),
    ];
    for (var i = 0; i < bars.length; i++) {
      final (offset, height) = bars[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(offset.dx, 134 - height, 7, height),
          const Radius.circular(3.5),
        ),
        Paint()
          ..color = i == 3
              ? const Color(0xFFFFD66B)
              : Colors.white.withValues(alpha: 0.38),
      );
    }

    // Tiny labels under chart.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(121, 139, 22, 3),
        const Radius.circular(1.5),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(152, 139, 16, 3),
        const Radius.circular(1.5),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );

    // Receipt slot.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(178, 68, 4, 20),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF2E2A72),
    );
  }

  void _drawCoin(Canvas canvas, Offset center, double radius, double fontSize) {
    // Coral ribbon behind the big coin.
    if (radius > 12) {
      canvas.save();
      canvas.translate(center.dx + 11, center.dy - radius - 6);
      canvas.rotate(0.42);
      final ribbon = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-5, -12, 10, 22),
        const Radius.circular(3),
      );
      canvas.drawRRect(ribbon, Paint()..color = _coral);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-5, 8, 6, 8),
          const Radius.circular(1),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.18),
      );
      canvas.restore();
    }

    final coinRect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center.translate(0, radius * 0.18),
      radius,
      Paint()
        ..color = const Color(0x331A1366)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.34),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 1.1,
          colors: const [_amberLight, _amber, Color(0xFFE08A10)],
        ).createShader(coinRect),
    );
    canvas.drawCircle(
      center,
      radius * 0.78,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.09,
    );

    final painter = TextPainter(
      text: TextSpan(
        text: '\$',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1,
          color: _amberDeep,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  void _drawPlants(Canvas canvas) {
    // Left plant.
    final stem = Paint()
      ..color = _mint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final stemPath = Path()
      ..moveTo(34, 160)
      ..quadraticBezierTo(30, 146, 34, 132);
    canvas.drawPath(stemPath, stem);

    _leaf(canvas, const Offset(24, 138), 17, 8, -0.72, _mint);
    _leaf(canvas, const Offset(42, 144), 16, 7.5, 0.62, _green);
    _leaf(canvas, const Offset(20, 150), 12, 6.5, -1.05, _sky);

    // Right plant.
    final rightStem = Path()
      ..moveTo(272, 162)
      ..quadraticBezierTo(276, 148, 271, 134);
    canvas.drawPath(rightStem, stem);
    _leaf(canvas, const Offset(280, 140), 15, 7, 0.78, _mint);
    _leaf(canvas, const Offset(263, 146), 14, 6.5, -0.6, _green);
    _leaf(canvas, const Offset(282, 152), 11, 5.5, 1.05, _sky);

    // Pebbles.
    canvas.drawOval(
      const Rect.fromLTWH(44, 158, 20, 9),
      Paint()..color = _coral.withValues(alpha: 0.92),
    );
    canvas.drawOval(
      const Rect.fromLTWH(228, 160, 16, 7.5),
      Paint()..color = _sky.withValues(alpha: 0.85),
    );
    canvas.drawOval(
      const Rect.fromLTWH(246, 162, 9, 4.5),
      Paint()..color = _mint.withValues(alpha: 0.9),
    );
  }

  void _leaf(
    Canvas canvas,
    Offset center,
    double length,
    double width,
    double angle,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, -length * 0.18),
        width: width,
        height: length,
      ),
      Paint()..color = color,
    );
    canvas.restore();
  }

  void _drawSparkles(Canvas canvas) {
    _star(
      canvas,
      const Offset(22, 34),
      6.5,
      Colors.white.withValues(alpha: 0.92),
    );
    _star(canvas, const Offset(284, 118), 5.0, _amberLight);
    _star(
      canvas,
      const Offset(96, 22),
      4.0,
      Colors.white.withValues(alpha: 0.75),
    );
    _star(
      canvas,
      const Offset(212, 22),
      4.5,
      Colors.white.withValues(alpha: 0.85),
    );

    // Plus sign accents.
    final plus = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(270, 24), const Offset(270, 36), plus);
    canvas.drawLine(const Offset(264, 30), const Offset(276, 30), plus);
    canvas.drawLine(const Offset(14, 120), const Offset(14, 128), plus);
    canvas.drawLine(const Offset(10, 124), const Offset(18, 124), plus);

    // Floating dot accents.
    canvas.drawCircle(const Offset(202, 64), 3, Paint()..color = _coral);
    canvas.drawCircle(const Offset(90, 122), 2.6, Paint()..color = _amberLight);
    canvas.drawCircle(const Offset(60, 34), 2.2, Paint()..color = _mint);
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

  void _softShadow(
    Canvas canvas,
    RRect rrect, {
    required double dy,
    required double blur,
    double alpha = 0.20,
  }) {
    canvas.drawRRect(
      rrect.shift(Offset(0, dy)),
      Paint()
        ..color = const Color(0xFF14104F).withValues(alpha: alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
