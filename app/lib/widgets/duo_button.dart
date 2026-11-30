import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'pressable.dart';

enum DuoButtonStyle { primary, secondary, blue, red, white, ghost, outline }

class DuoButton extends StatelessWidget {
  const DuoButton({
    super.key,
    required this.label,
    this.onPressed,
    this.style = DuoButtonStyle.primary,
    this.color,
    this.expand = true,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final DuoButtonStyle style;

  /// Overrides the face colour (for unit-coloured buttons).
  final Color? color;
  final bool expand;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    late Color face, lip, text;
    BoxBorder? border;
    if (!enabled && !loading) {
      face = AppColors.locked;
      lip = AppColors.locked;
      text = AppColors.faint;
    } else {
      switch (style) {
        case DuoButtonStyle.primary:
          face = color ?? AppColors.brand;
          lip = darken(face);
          text = Colors.white;
        case DuoButtonStyle.blue:
          face = AppColors.blue;
          lip = AppColors.blueDark;
          text = Colors.white;
        case DuoButtonStyle.red:
          face = AppColors.red;
          lip = AppColors.redDark;
          text = Colors.white;
        case DuoButtonStyle.secondary:
          face = Colors.white;
          lip = AppColors.border;
          text = AppColors.blue;
          border = Border.all(color: AppColors.border, width: 2);
        case DuoButtonStyle.white:
          face = Colors.white;
          lip = const Color(0x22000000);
          text = color ?? AppColors.brand;
        case DuoButtonStyle.outline:
          // Tinted face with a border in [color], e.g. UNDO on a yellow panel.
          final c = color ?? AppColors.blue;
          face = Color.alphaBlend(c.withValues(alpha: 0.12), Colors.white);
          lip = c.withValues(alpha: 0.6);
          text = darken(c, 0.15);
          border = Border.all(color: lip, width: 2);
        case DuoButtonStyle.ghost:
          return TextButton(
            onPressed: onPressed,
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                color: color ?? AppColors.blue,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          );
      }
    }
    final content = SizedBox(
      height: 50,
      child: Center(
        child: loading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 3, color: text),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: text, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label.toUpperCase(),
                        style: TextStyle(
                          color: text,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
    final button = Pressable3D(
      color: face,
      lipColor: lip,
      border: border,
      onTap: enabled ? onPressed : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: content,
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
