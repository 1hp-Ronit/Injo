import 'package:flutter/material.dart';

import '../../data/models/mood.dart';
import '../theme/injo_palette.dart';

class SwipeDeleteBackground extends StatelessWidget {
  const SwipeDeleteBackground({
    super.key,
    this.bottomMargin = 0,
  });

  final double bottomMargin;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final danger = Mood.awful.colorFor(palette.brightness);
    return Container(
      margin: EdgeInsets.only(bottom: bottomMargin),
      padding: const EdgeInsets.only(right: 18),
      alignment: Alignment.centerRight,
      decoration: BoxDecoration(
        color: danger.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        Icons.delete_outline_rounded,
        color: danger,
        size: 21,
      ),
    );
  }
}
