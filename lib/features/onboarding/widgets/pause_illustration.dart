import 'package:flutter/material.dart';

import '../../../core/theme/injo_palette.dart';

class PauseIllustration extends StatelessWidget {
  const PauseIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return SizedBox(
      width: 200,
      height: 76,
      child: CustomPaint(
        painter: _PauseIllustrationPainter(
          strokeColor: palette.borderControl,
          nodeColor: palette.textPrimary,
        ),
      ),
    );
  }
}

class _PauseIllustrationPainter extends CustomPainter {
  const _PauseIllustrationPainter({
    required this.strokeColor,
    required this.nodeColor,
  });

  final Color strokeColor;
  final Color nodeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const cardW = 58.0;
    const cardH = 48.0;
    const radius = 8.0;

    final cardPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final leftCard = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, cy - cardH / 2, cardW, cardH),
      const Radius.circular(radius),
    );
    final rightCard = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width - cardW - 8, cy - cardH / 2, cardW, cardH),
      const Radius.circular(radius),
    );

    canvas.drawRRect(leftCard, cardPaint);
    canvas.drawRRect(rightCard, cardPaint);

    // Inner text lines on left card
    canvas.drawLine(
      Offset(20, cy - 6),
      Offset(52, cy - 6),
      cardPaint,
    );
    canvas.drawLine(
      Offset(20, cy + 6),
      Offset(42, cy + 6),
      cardPaint,
    );

    // Inner text lines on right card
    final rx = size.width - cardW - 8;
    canvas.drawLine(
      Offset(rx + 12, cy - 6),
      Offset(rx + 44, cy - 6),
      cardPaint,
    );
    canvas.drawLine(
      Offset(rx + 12, cy + 6),
      Offset(rx + 34, cy + 6),
      cardPaint,
    );

    // Connecting line with hollow pause node in the gap
    final centerX = size.width / 2;
    const nodeR = 7.5;
    canvas.drawLine(
      Offset(8 + cardW, cy),
      Offset(centerX - nodeR, cy),
      cardPaint,
    );
    canvas.drawLine(
      Offset(centerX + nodeR, cy),
      Offset(rx, cy),
      cardPaint,
    );
    canvas.drawCircle(
      Offset(centerX, cy),
      nodeR,
      Paint()
        ..color = nodeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9,
    );
  }

  @override
  bool shouldRepaint(covariant _PauseIllustrationPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.nodeColor != nodeColor;
}
