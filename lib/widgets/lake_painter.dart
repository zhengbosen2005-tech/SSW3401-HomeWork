import 'dart:math' as math;

import 'package:flutter/material.dart';

// 首页风景直接由 Flutter 绘制，离线也能显示。仅在主题切换时重画。
class LakePainter extends CustomPainter {
  const LakePainter({required this.night});
  final bool night;
  @override
  bool shouldRepaint(covariant LakePainter oldDelegate) =>
      night != oldDelegate.night;
  @override
  void paint(Canvas canvas, Size size) {
    const bounds = Rect.fromLTWH(0, 0, 360, 182);
    canvas.save();
    canvas.scale(size.width / 360, size.height / 182);
    final p = Paint();
    void shape(Path path, int color) =>
        canvas.drawPath(path, Paint()..color = Color(color));
    canvas.drawRect(
      bounds,
      p
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: night
              ? const [Color(0xFF122338), Color(0xFF3B6280), Color(0xFF142B3D)]
              : const [
                  Color(0xFF72B49F),
                  Color(0xFFF4DE9C),
                  Color(0xFFF1AD72),
                  Color(0xFF255047),
                ],
          stops: night ? null : const [0, 0.52, 0.67, 1],
        ).createShader(bounds),
    );
    const sun = Offset(273, 61);
    final aspect = (size.height / 182) / (size.width / 360);
    canvas.save();
    canvas.translate(sun.dx, sun.dy);
    canvas.scale(aspect.clamp(0.76, 1.24), 1);
    final glow = night ? const Color(0xFFD9EFFF) : const Color(0xFFFFF2B7);
    canvas.drawCircle(Offset.zero, 47, Paint()..color = glow.withAlpha(28));
    canvas.drawCircle(Offset.zero, 34, Paint()..color = glow.withAlpha(58));
    canvas.drawCircle(Offset.zero, 23, Paint()..color = glow);
    canvas.restore();
    final random = math.Random(19);
    if (night) {
      for (int i = 0; i < 36; i++) {
        canvas.drawCircle(
          Offset(155 + random.nextDouble() * 205, random.nextDouble() * 67),
          random.nextDouble() * 0.9 + 0.3,
          Paint()..color = Colors.white70,
        );
      }
    } else {
      for (final bird in [
        (221.0, 39.0, 6.0),
        (235.0, 32.0, 4.0),
        (212.0, 48.0, 3.6),
      ]) {
        final (x, y, w) = bird;
        canvas.drawPath(
          Path()
            ..moveTo(x - w, y - 2)
            ..quadraticBezierTo(x - 1, y - 2, x, y + 1)
            ..quadraticBezierTo(x + 2, y - 2, x + w, y - 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 1.15
            ..color = const Color(0xFF295F55),
        );
      }
    }
    shape(
      Path()
        ..moveTo(60, 88)
        ..lineTo(172, 51)
        ..lineTo(207, 77)
        ..lineTo(228, 68)
        ..lineTo(249, 84)
        ..lineTo(278, 73)
        ..lineTo(294, 81)
        ..lineTo(336, 49)
        ..lineTo(360, 60)
        ..lineTo(360, 135)
        ..lineTo(60, 135)
        ..close(),
      night ? 0xFF35536A : 0xFF91AA80,
    );
    shape(
      Path()
        ..moveTo(40, 88)
        ..lineTo(160, 62)
        ..lineTo(221, 84)
        ..lineTo(256, 104)
        ..lineTo(285, 90)
        ..lineTo(308, 83)
        ..lineTo(360, 59)
        ..lineTo(360, 140)
        ..lineTo(40, 140)
        ..close(),
      night ? 0xFF233E56 : 0xFF548873,
    );
    const water = Rect.fromLTWH(35, 105, 325, 77);
    canvas.drawRect(
      water,
      p
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: night
              ? const [Color(0xFF7DA7B6), Color(0xFF1F5064)]
              : const [Color(0xFFFFDE97), Color(0xFF73AD92), Color(0xFF35756B)],
        ).createShader(water),
    );
    for (int i = 0; i < 38; i++) {
      final y = 105 + random.nextDouble() * 59;
      final x = 270 + (random.nextDouble() - 0.5) * (y - 82);
      final w = random.nextDouble() * 18;
      canvas.drawLine(
        Offset(x - w / 2, y),
        Offset(x + w / 2, y),
        Paint()
          ..strokeWidth = 1.2
          ..color = glow.withAlpha(145),
      );
    }
    void pine(double x, double y, double h, int color) {
      final q = Path()
        ..moveTo(x - 0.02 * h, y)
        ..lineTo(x + 0.02 * h, y)
        ..lineTo(x, y - h)
        ..close();
      for (int n = 0; n < 5; n++) {
        final width = h * (0.068 + 0.021 * n);
        final base = y - h * (0.72 - n * 0.146);
        q
          ..moveTo(x, base - h * (0.28 + 0.029 * n))
          ..lineTo(x + width, base)
          ..lineTo(x, base - 0.02 * h)
          ..lineTo(x - width, base)
          ..close();
      }
      q.fillType = PathFillType.nonZero;
      shape(q, color);
    }

    final far = night ? 0xFF192F47 : 0xFF2B655C;
    shape(
      Path()
        ..moveTo(360, 67)
        ..lineTo(288, 109)
        ..lineTo(360, 117)
        ..close(),
      far,
    );
    for (double x = 289; x < 364; x += 2.8) {
      pine(
        x,
        109 - (x - 289) * 0.40,
        (x - 287) * 0.23 + random.nextDouble() * 10,
        far,
      );
    }
    shape(
      Path()
        ..moveTo(0, 58)
        ..lineTo(125, 56)
        ..lineTo(188, 87)
        ..lineTo(260, 111)
        ..lineTo(220, 119)
        ..lineTo(0, 148)
        ..close(),
      far,
    );
    for (double x = 175; x < 247; x += 2.6) {
      pine(
        x,
        88 + (x - 176) * 0.34,
        (248 - x) * 0.22 + random.nextDouble() * 12,
        far,
      );
    }
    final mid = night ? 0xFF142F3D : 0xFF20574C;
    shape(
      Path()
        ..moveTo(0, 107)
        ..lineTo(190, 108)
        ..lineTo(244, 135)
        ..lineTo(0, 174)
        ..close(),
      mid,
    );
    for (double x = 130; x < 236; x += 4.2) {
      pine(
        x,
        98 + (x - 130) * 0.38,
        (236 - x) * 0.3 + random.nextDouble() * 16,
        mid,
      );
    }
    final near = night ? 0xFF091F2F : 0xFF103E36;
    shape(
      Path()
        ..moveTo(360, 110)
        ..quadraticBezierTo(334, 131, 302, 144)
        ..lineTo(211, 182)
        ..lineTo(360, 182)
        ..close(),
      near,
    );
    for (double x = 288; x < 370; x += 5.4) {
      pine(
        x,
        157 - (x - 288) * 0.41,
        (x - 287) * 0.58 + random.nextDouble() * 16,
        near,
      );
    }
    pine(335, 142, 92, near);
    pine(313, 154, 66, near);
    shape(
      Path()
        ..moveTo(0, 129)
        ..quadraticBezierTo(155, 119, 286, 182)
        ..lineTo(0, 182)
        ..close(),
      near,
    );
    for (double x = 160; x < 257; x += 6) {
      pine(x, 143 + (x - 160) * 0.37, random.nextDouble() * 34 + 10, near);
    }
    pine(195, 167, 70, near);
    final shade = Color(night ? 0xFF0A2233 : 0xFF103D35);
    canvas.drawRect(
      bounds,
      p
        ..shader = LinearGradient(
          colors: [
            shade,
            shade.withAlpha(241),
            shade.withAlpha(169),
            shade.withAlpha(0),
          ],
          stops: const [0, 0.32, 0.493, 0.70],
        ).createShader(bounds),
    );
    canvas.restore();
  }
}
