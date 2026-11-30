import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Rounded progress bar with the Duolingo highlight stripe.
class DuoProgressBar extends StatelessWidget {
  const DuoProgressBar({
    super.key,
    required this.value,
    this.color = AppColors.brand,
    this.height = 16,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        color: AppColors.border,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => FractionallySizedBox(
            widthFactor: v,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(height),
              ),
              alignment: Alignment.topCenter,
              padding: EdgeInsets.only(
                top: height * 0.22,
                left: height * 0.5,
                right: height * 0.5,
              ),
              child: v > 0.04
                  ? Container(
                      height: height * 0.22,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(height),
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
