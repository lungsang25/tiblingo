import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/characters.dart';
import '../core/theme.dart';

/// Shows a character's art for the given pose, or a drawn placeholder buddy
/// until the real PNG is added under `assets/characters/{key}/{pose}.png`.
class CharacterImage extends StatelessWidget {
  const CharacterImage({
    super.key,
    required this.characterKey,
    this.pose = Pose.idle,
    this.size = 120,
  });

  final String characterKey;
  final Pose pose;
  final double size;

  @override
  Widget build(BuildContext context) {
    final info = characterFor(characterKey);
    return SizedBox(
      width: size,
      height: size / pose.aspect,
      child: Image.asset(
        info.asset(pose),
        fit: BoxFit.contain,
        // Missing pose art → fall back to the character's idle art, and only
        // draw the placeholder when the character has no art at all.
        errorBuilder: (context, error, stack) => pose == Pose.idle
            ? PlaceholderCharacter(info: info, pose: pose)
            : Image.asset(
                info.asset(Pose.idle),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) =>
                    PlaceholderCharacter(info: info, pose: pose),
              ),
      ),
    );
  }
}

class PlaceholderCharacter extends StatelessWidget {
  const PlaceholderCharacter({
    super.key,
    required this.info,
    required this.pose,
  });

  final CharacterInfo info;
  final Pose pose;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${info.name} (${pose.name})',
      child: CustomPaint(painter: _BuddyPainter(info.color, pose)),
    );
  }
}

class _BuddyPainter extends CustomPainter {
  _BuddyPainter(this.color, this.pose);

  final Color color;
  final Pose pose;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final body = Rect.fromLTWH(w * 0.14, h * 0.12, w * 0.72, h * 0.82);
    final rrect = RRect.fromRectAndRadius(body, Radius.circular(w * 0.36));
    canvas.drawRRect(
      rrect.shift(Offset(0, h * 0.03)),
      Paint()..color = darken(color, 0.15),
    );
    canvas.drawRRect(rrect, Paint()..color = color);
    // belly
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.7),
        width: w * 0.44,
        height: h * 0.34,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
    // ears / tufts
    final tuft = Paint()..color = darken(color, 0.08);
    canvas.drawCircle(Offset(w * 0.28, h * 0.16), w * 0.09, tuft);
    canvas.drawCircle(Offset(w * 0.72, h * 0.16), w * 0.09, tuft);
    // eyes
    final eyeY = h * 0.38;
    for (final x in [w * 0.38, w * 0.62]) {
      canvas.drawCircle(
        Offset(x, eyeY),
        w * 0.1,
        Paint()..color = Colors.white,
      );
      final dy = pose == Pose.sad ? w * 0.03 : 0.0;
      canvas.drawCircle(
        Offset(x, eyeY + dy),
        w * 0.05,
        Paint()..color = AppColors.ink,
      );
      canvas.drawCircle(
        Offset(x + w * 0.018, eyeY + dy - w * 0.018),
        w * 0.015,
        Paint()..color = Colors.white,
      );
    }
    if (pose == Pose.sad) {
      final brow = Paint()
        ..color = AppColors.ink
        ..strokeWidth = w * 0.025
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(w * 0.3, h * 0.26),
        Offset(w * 0.44, h * 0.29),
        brow,
      );
      canvas.drawLine(
        Offset(w * 0.7, h * 0.26),
        Offset(w * 0.56, h * 0.29),
        brow,
      );
    }
    // cheeks
    if (pose == Pose.happy) {
      final blush = Paint()..color = const Color(0x55FF4B4B);
      canvas.drawCircle(Offset(w * 0.27, h * 0.5), w * 0.05, blush);
      canvas.drawCircle(Offset(w * 0.73, h * 0.5), w * 0.05, blush);
    }
    // beak / mouth
    final mouth = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.03
      ..strokeCap = StrokeCap.round;
    final mouthRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.52),
      width: w * 0.2,
      height: h * 0.12,
    );
    switch (pose) {
      case Pose.happy ||
          Pose.wave ||
          Pose.pencil ||
          Pose.cheer ||
          Pose.ready ||
          Pose.crossed ||
          Pose.perfect ||
          Pose.lift:
        canvas.drawArc(
          mouthRect,
          0,
          math.pi,
          true,
          Paint()..color = AppColors.ink,
        );
      case Pose.sad:
        canvas.drawArc(
          mouthRect.shift(Offset(0, h * 0.05)),
          math.pi,
          math.pi,
          false,
          mouth,
        );
      case Pose.talk || Pose.notes:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * 0.5, h * 0.53),
            width: w * 0.12,
            height: h * 0.1,
          ),
          Paint()..color = AppColors.ink,
        );
      case Pose.idle:
        canvas.drawArc(
          mouthRect.shift(Offset(0, -h * 0.03)),
          0.3,
          math.pi - 0.6,
          false,
          mouth,
        );
    }
    // arms
    final arm = Paint()..color = darken(color, 0.08);
    final up = pose == Pose.happy;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.12, up ? h * 0.42 : h * 0.62),
        width: w * 0.14,
        height: h * 0.26,
      ),
      arm,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.88, up ? h * 0.42 : h * 0.62),
        width: w * 0.14,
        height: h * 0.26,
      ),
      arm,
    );
  }

  @override
  bool shouldRepaint(_BuddyPainter old) =>
      old.color != color || old.pose != pose;
}
