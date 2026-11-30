import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// A soft blurred ellipse that reads as a character's shadow on the ground.
class GroundShadow extends StatelessWidget {
  const GroundShadow({super.key, required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 0.16;
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: width / 20, sigmaY: width / 40),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.22),
            borderRadius: BorderRadius.all(
              Radius.elliptical(width / 2, height / 2),
            ),
          ),
        ),
      ),
    );
  }
}

/// Stands [child] (a character image whose feet touch its bottom edge) on a
/// [GroundShadow].
class OnGround extends StatelessWidget {
  const OnGround({super.key, required this.child, required this.shadowWidth});

  final Widget child;
  final double shadowWidth;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          bottom: -shadowWidth * 0.075,
          child: GroundShadow(width: shadowWidth),
        ),
        child,
      ],
    );
  }
}
