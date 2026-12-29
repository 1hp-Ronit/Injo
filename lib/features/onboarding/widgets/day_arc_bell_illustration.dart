import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/injo_palette.dart';

class DayArcBellIllustration extends StatelessWidget {
  const DayArcBellIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return SizedBox(
      width: 240,
      height: 112,
      child: CustomPaint(
        painter: _DayArcBellPainter(
          strokeColor: palette.borderControl,
          highlightColor: palette.textPrimary,
          backgroundColor: palette.background,
        ),
      ),
    );
  }
}

class _DayArcBellPainter extends CustomPainter {
  const _DayArcBellPainter({
    required this.strokeColor,
    required this.highlightColor,
    required this.backgroundColor,
  });

  final Color strokeColor;
  final Color highlightColor;
  final Color backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final horizonY = size.height - 16;
    const arcR = 54.0;

    final dimPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final hiPaint = Paint()
      ..color = highlightColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Horizon line
    canvas.drawLine(
      Offset(28, horizonY),
      Offset(size.width - 28, horizonY),
      dimPaint,
    );

    // Day arc semicircle
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, horizonY), radius: arcR),
      math.pi,
      math.pi,
      false,
      dimPaint,
    );

    // Small marker dots along the arc
    for (final angle in [-3 * math.pi / 4, -math.pi / 4]) {
      final dot = Offset(
        cx + math.cos(angle) * arcR,
        horizonY + math.sin(angle) * arcR,
      );
      canvas.drawCircle(dot, 3.2, Paint()..color = backgroundColor);
      canvas.drawCircle(dot, 3.2, dimPaint);
    }

    // Sunrise icon on the left
    final sunCx = cx - arcR - 28;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(sunCx, horizonY - 4), radius: 8),
      math.pi,
      math.pi,
      false,
      hiPaint,
    );
    for (final a in [-math.pi / 2, -3 * math.pi / 4, -math.pi / 4, -math.pi, 0.0]) {
      canvas.drawLine(
        Offset(sunCx + math.cos(a) * 12, (horizonY - 4) + math.sin(a) * 12),
        Offset(sunCx + math.cos(a) * 15.5, (horizonY - 4) + math.sin(a) * 15.5),
        hiPaint,
      );
    }

    // Crescent moon icon on the right
    final moonCx = cx + arcR + 26;
    final moonCy = horizonY - 12;
    final outer = Path()
      ..addOval(Rect.fromCircle(center: Offset(moonCx, moonCy), radius: 9));
    final inner = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(moonCx + 4.5, moonCy - 2), radius: 7.5),
      );
    final crescent = Path.combine(PathOperation.difference, outer, inner);
    canvas.drawPath(crescent, hiPaint);

    // Bell icon at the apex of the arc
    final bellTopY = horizonY - arcR - 24;
    final bellRect = Rect.fromCenter(
      center: Offset(cx, bellTopY + 12),
      width: 24,
      height: 24,
    );
    canvas.drawCircle(Offset(cx, bellTopY + 12), 14, Paint()..color = backgroundColor);

    final bellPath = Path()
      ..moveTo(bellRect.left + 3, bellRect.bottom - 5)
      ..lineTo(bellRect.right - 3, bellRect.bottom - 5)
      ..quadraticBezierTo(
        bellRect.right - 5,
        bellRect.top + 5,
        cx,
        bellRect.top + 4,
      )
      ..quadraticBezierTo(
        bellRect.left + 5,
        bellRect.top + 5,
        bellRect.left + 3,
        bellRect.bottom - 5,
      )
      ..close();
    canvas.drawPath(bellPath, hiPaint);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, bellRect.bottom - 4.5), radius: 3.5),
      0,
      math.pi,
      false,
      hiPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DayArcBellPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.highlightColor != highlightColor ||
      oldDelegate.backgroundColor != backgroundColor;
}
