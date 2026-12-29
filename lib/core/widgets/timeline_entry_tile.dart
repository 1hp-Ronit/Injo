import 'package:flutter/material.dart';

class TimelineEntryTile extends StatelessWidget {
  const TimelineEntryTile({
    super.key,
    required this.timestamp,
    required this.text,
    required this.nodeColor,
    required this.isFirstOfDay,
    this.upperColor,
    this.lowerColor,
    this.onTap,
    this.textColor,
    this.timestampColor,
  });

  final String timestamp;
  final String text;
  final Color nodeColor;

  /// When true, renders a hollow ring (first check-in of the day).
  final bool isFirstOfDay;

  /// Color of the entry immediately above this one (null if top row).
  final Color? upperColor;

  /// Color of the entry immediately below this one (null if bottom row).
  final Color? lowerColor;

  final VoidCallback? onTap;
  final Color? textColor;
  final Color? timestampColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveText = textColor ?? theme.colorScheme.onSurface;
    final effectiveTimestamp =
        timestampColor ?? theme.colorScheme.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 20,
              child: CustomPaint(
                painter: _TimelineRailPainter(
                  nodeColor: nodeColor,
                  isHollow: isFirstOfDay,
                  upperColor: upperColor,
                  lowerColor: lowerColor,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timestamp,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: effectiveTimestamp,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      text,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: effectiveText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineRailPainter extends CustomPainter {
  const _TimelineRailPainter({
    required this.nodeColor,
    required this.isHollow,
    required this.upperColor,
    required this.lowerColor,
  });

  final Color nodeColor;
  final bool isHollow;
  final Color? upperColor;
  final Color? lowerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2 - 2;
    // Aligns node roughly with the first line of entry body text below timestamp.
    const nodeCenterY = 33.5;
    const nodeRadius = 4.2;
    const ringStroke = 1.9;
    final lineGap = isHollow ? nodeRadius + ringStroke * 0.65 : nodeRadius * 0.5;
    const lineWidth = 1.6;

    if (upperColor != null) {
      final midColor = Color.lerp(upperColor!, nodeColor, 0.5)!;
      final topRect = Rect.fromLTRB(
        centerX - lineWidth / 2,
        0,
        centerX + lineWidth / 2,
        (nodeCenterY - lineGap).clamp(0.0, size.height),
      );
      if (topRect.height > 0) {
        final paint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [midColor, nodeColor],
          ).createShader(topRect);
        canvas.drawRect(topRect, paint);
      }
    }

    if (lowerColor != null) {
      final midColor = Color.lerp(nodeColor, lowerColor!, 0.5)!;
      final bottomTop = (nodeCenterY + lineGap).clamp(0.0, size.height);
      final bottomRect = Rect.fromLTRB(
        centerX - lineWidth / 2,
        bottomTop,
        centerX + lineWidth / 2,
        size.height,
      );
      if (bottomRect.height > 0) {
        final paint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [nodeColor, midColor],
          ).createShader(bottomRect);
        canvas.drawRect(bottomRect, paint);
      }
    }

    final center = Offset(centerX, nodeCenterY);
    if (isHollow) {
      canvas.drawCircle(
        center,
        nodeRadius,
        Paint()
          ..color = nodeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = ringStroke,
      );
    } else {
      canvas.drawCircle(
        center,
        nodeRadius,
        Paint()
          ..color = nodeColor
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimelineRailPainter oldDelegate) =>
      oldDelegate.nodeColor != nodeColor ||
      oldDelegate.isHollow != isHollow ||
      oldDelegate.upperColor != upperColor ||
      oldDelegate.lowerColor != lowerColor;
}
