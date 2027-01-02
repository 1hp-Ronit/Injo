import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/injo_palette.dart';

class InjoSwitch extends StatelessWidget {
  const InjoSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final enabled = onChanged != null;

    final trackColor = value
        ? palette.accent.withValues(alpha: enabled ? 0.24 : 0.12)
        : palette.background;
    final borderColor = value
        ? palette.accent.withValues(alpha: enabled ? 0.9 : 0.45)
        : palette.borderControl.withValues(alpha: enabled ? 1.0 : 0.5);
    final thumbColor = value
        ? palette.accent
        : palette.textSecondary.withValues(alpha: 0.55);

    return Semantics(
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onChanged!(!value);
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: 50,
            height: 29,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: trackColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderColor, width: 1.4),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: thumbColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
