import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'pressable.dart';

/// Selectable card used for onboarding answers and exercise choices.
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.child,
    required this.selected,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.disabled = false,
    this.correct,
  });

  final Widget child;
  final bool selected;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final bool disabled;

  /// After checking: true paints a selected tile green, false paints it red.
  final bool? correct;

  /// Text colour for content inside a tile in the given state.
  static Color inkFor({required bool selected, bool? correct}) {
    if (!selected) return AppColors.ink;
    return switch (correct) {
      true => AppColors.greenDark,
      false => AppColors.redDark,
      null => AppColors.blue,
    };
  }

  @override
  Widget build(BuildContext context) {
    final (fill, borderColor) = !selected
        ? (Colors.white, AppColors.border)
        : switch (correct) {
            true => (AppColors.greenLight, const Color(0xFFA5ED6E)),
            false => (AppColors.redLight, const Color(0xFFFFB2B2)),
            null => (AppColors.blueLight, const Color(0xFF84D8FF)),
          };
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: Pressable3D(
        color: fill,
        lipColor: borderColor,
        border: Border.all(color: borderColor, width: 2),
        lip: 3,
        onTap: disabled ? null : onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
