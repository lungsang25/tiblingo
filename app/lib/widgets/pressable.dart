import 'package:flutter/material.dart';

/// The chunky Duolingo 3D surface: a face sitting on a darker "lip" that
/// sinks when pressed.
class Pressable3D extends StatefulWidget {
  const Pressable3D({
    super.key,
    required this.child,
    required this.color,
    required this.lipColor,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.lip = 4,
    this.border,
    this.shape = BoxShape.rectangle,
    this.gradient,
    this.shadows,
  });

  final Widget child;
  final Color color;
  final Color lipColor;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final double lip;
  final BoxBorder? border;
  final BoxShape shape;

  /// Optional shading for the face (replaces the flat [color]).
  final Gradient? gradient;

  /// Optional drop shadow under the whole button.
  final List<BoxShadow>? shadows;

  @override
  State<Pressable3D> createState() => _Pressable3DState();
}

class _Pressable3DState extends State<Pressable3D> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final lip = _down ? 0.0 : widget.lip;
    final radius = widget.shape == BoxShape.circle ? null : widget.borderRadius;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: Padding(
        padding: EdgeInsets.only(top: widget.lip - lip),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          decoration: BoxDecoration(
            color: widget.lipColor,
            borderRadius: radius,
            shape: widget.shape,
            boxShadow: widget.shadows,
          ),
          padding: EdgeInsets.only(bottom: lip),
          child: Container(
            decoration: BoxDecoration(
              color: widget.gradient == null ? widget.color : null,
              gradient: widget.gradient,
              borderRadius: radius,
              shape: widget.shape,
              border: widget.border,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
