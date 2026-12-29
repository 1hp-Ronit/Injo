import 'package:flutter/material.dart';

import '../../data/models/mood.dart';

class MoodIcon extends StatelessWidget {
  const MoodIcon({
    super.key,
    required this.mood,
    required this.color,
    this.size = 24,
    this.strokeWidth = 1.7,
  });

  final Mood mood;
  final Color color;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MoodFacePainter(
        mood: mood,
        color: color,
        strokeWidth: strokeWidth,
      ),
    );
  }
}

class _MoodFacePainter extends CustomPainter {
  const _MoodFacePainter({
    required this.mood,
    required this.color,
    required this.strokeWidth,
  });

  final Mood mood;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final radius = (w / 2) - strokeWidth * 0.8;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, stroke);

    final eyeY = h * 0.40;
    final eyeOffsetX = w * 0.16;
    final eyeRadius = w * 0.052;

    if (mood == Mood.awful) {
      final browPaint = stroke..strokeWidth = strokeWidth * 0.9;
      canvas.drawLine(
        Offset(center.dx - eyeOffsetX - w * 0.06, eyeY - h * 0.09),
        Offset(center.dx - eyeOffsetX + w * 0.06, eyeY - h * 0.03),
        browPaint,
      );
      canvas.drawLine(
        Offset(center.dx + eyeOffsetX + w * 0.06, eyeY - h * 0.09),
        Offset(center.dx + eyeOffsetX - w * 0.06, eyeY - h * 0.03),
        browPaint,
      );
      canvas.drawCircle(Offset(center.dx - eyeOffsetX, eyeY + h * 0.03), eyeRadius, fill);
      canvas.drawCircle(Offset(center.dx + eyeOffsetX, eyeY + h * 0.03), eyeRadius, fill);
    } else {
      canvas.drawCircle(Offset(center.dx - eyeOffsetX, eyeY), eyeRadius, fill);
      canvas.drawCircle(Offset(center.dx + eyeOffsetX, eyeY), eyeRadius, fill);
    }

    final mouthPath = Path();
    switch (mood) {
      case Mood.awful:
        mouthPath
          ..moveTo(w * 0.31, h * 0.72)
          ..quadraticBezierTo(w * 0.50, h * 0.54, w * 0.69, h * 0.72);
        canvas.drawPath(mouthPath, stroke);
      case Mood.low:
        mouthPath
          ..moveTo(w * 0.33, h * 0.70)
          ..quadraticBezierTo(w * 0.50, h * 0.56, w * 0.67, h * 0.70);
        canvas.drawPath(mouthPath, stroke);
      case Mood.okay:
        canvas.drawLine(
          Offset(w * 0.33, h * 0.65),
          Offset(w * 0.67, h * 0.65),
          stroke,
        );
      case Mood.good:
        mouthPath
          ..moveTo(w * 0.32, h * 0.60)
          ..quadraticBezierTo(w * 0.50, h * 0.76, w * 0.68, h * 0.60);
        canvas.drawPath(mouthPath, stroke);
      case Mood.great:
        mouthPath
          ..moveTo(w * 0.30, h * 0.58)
          ..lineTo(w * 0.70, h * 0.58)
          ..quadraticBezierTo(w * 0.68, h * 0.78, w * 0.50, h * 0.78)
          ..quadraticBezierTo(w * 0.32, h * 0.78, w * 0.30, h * 0.58)
          ..close();
        canvas.drawPath(mouthPath, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _MoodFacePainter oldDelegate) =>
      oldDelegate.mood != mood ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
