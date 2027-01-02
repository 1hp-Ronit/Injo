import 'dart:math' as math;

import 'package:flutter/material.dart';

enum InjoNavIconType { today, todos, review, history, settings }

class InjoNavIcon extends StatelessWidget {
  const InjoNavIcon({
    super.key,
    required this.type,
    required this.color,
    this.size = 22,
  });

  final InjoNavIconType type;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _NavIconPainter(type: type, color: color),
    );
  }
}

class _NavIconPainter extends CustomPainter {
  const _NavIconPainter({required this.type, required this.color});

  final InjoNavIconType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h / 2);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (type) {
      case InjoNavIconType.today:
        final r = w * 0.19;
        canvas.drawCircle(c, r, stroke);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final inner = w * 0.30;
          final outer = w * 0.43;
          canvas.drawLine(
            Offset(c.dx + math.cos(a) * inner, c.dy + math.sin(a) * inner),
            Offset(c.dx + math.cos(a) * outer, c.dy + math.sin(a) * outer),
            stroke,
          );
        }
      case InjoNavIconType.todos:
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTRB(w * 0.16, h * 0.16, w * 0.84, h * 0.84),
          Radius.circular(w * 0.16),
        );
        canvas.drawRRect(rect, stroke);
        // Subtle checkmark + two lines inside rounded square (read-only list glyph).
        final check = Path()
          ..moveTo(w * 0.30, h * 0.38)
          ..lineTo(w * 0.37, h * 0.45)
          ..lineTo(w * 0.48, h * 0.32);
        canvas.drawPath(check, stroke);
        canvas.drawLine(
          Offset(w * 0.56, h * 0.39),
          Offset(w * 0.72, h * 0.39),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.31, h * 0.63),
          Offset(w * 0.72, h * 0.63),
          stroke,
        );
      case InjoNavIconType.review:
        final horizonY = h * 0.67;
        canvas.drawLine(
          Offset(w * 0.12, horizonY),
          Offset(w * 0.88, horizonY),
          stroke,
        );
        final arcRect = Rect.fromCenter(
          center: Offset(w * 0.50, horizonY),
          width: w * 0.42,
          height: h * 0.42,
        );
        canvas.drawArc(arcRect, math.pi, math.pi, false, stroke);
        const rayAngles = [-math.pi / 2, -3 * math.pi / 4, -math.pi / 4];
        for (final a in rayAngles) {
          canvas.drawLine(
            Offset(
              w * 0.50 + math.cos(a) * w * 0.30,
              horizonY + math.sin(a) * h * 0.30,
            ),
            Offset(
              w * 0.50 + math.cos(a) * w * 0.42,
              horizonY + math.sin(a) * h * 0.42,
            ),
            stroke,
          );
        }
        canvas.drawLine(
          Offset(w * 0.25, h * 0.82),
          Offset(w * 0.75, h * 0.82),
          stroke,
        );
      case InjoNavIconType.history:
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTRB(w * 0.16, h * 0.22, w * 0.84, h * 0.84),
          Radius.circular(w * 0.12),
        );
        canvas.drawRRect(rect, stroke);
        canvas.drawLine(
          Offset(w * 0.16, h * 0.42),
          Offset(w * 0.84, h * 0.42),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.34, h * 0.13),
          Offset(w * 0.34, h * 0.27),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.66, h * 0.13),
          Offset(w * 0.66, h * 0.27),
          stroke,
        );
      case InjoNavIconType.settings:
        final ys = [h * 0.32, h * 0.68];
        final knobXs = [w * 0.62, w * 0.38];
        const r = 2.6;
        for (var i = 0; i < 2; i++) {
          final y = ys[i];
          final kx = knobXs[i];
          canvas.drawLine(Offset(w * 0.14, y), Offset(kx - r, y), stroke);
          canvas.drawCircle(Offset(kx, y), r, stroke);
          canvas.drawLine(Offset(kx + r, y), Offset(w * 0.86, y), stroke);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _NavIconPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}
