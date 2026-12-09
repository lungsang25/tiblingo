import 'package:flutter/material.dart';

import '../core/characters.dart';
import '../core/theme.dart';
import 'character_image.dart';
import 'ground_shadow.dart';

/// Rounded bubble with a little tail pointing left at the speaker, or down at
/// a speaker standing below it ([tailDown]).
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({
    super.key,
    required this.child,
    this.tailLeft = true,
    this.tailDown = false,
  });

  final Widget child;
  final bool tailLeft;
  final bool tailDown;

  static const _downTail = 12.0;

  @override
  Widget build(BuildContext context) {
    final left = tailLeft && !tailDown;
    return CustomPaint(
      painter: _BubblePainter(tailLeft: left, tailDown: tailDown),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          left ? 26 : 16,
          12,
          16,
          tailDown ? 12 + _downTail : 12,
        ),
        child: child,
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter({required this.tailLeft, required this.tailDown});

  final bool tailLeft;
  final bool tailDown;

  @override
  void paint(Canvas canvas, Size size) {
    const tail = 10.0;
    final left = tailLeft ? tail : 0.0;
    final bottom = tailDown ? SpeechBubble._downTail : 0.0;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, 0, size.width - left, size.height - bottom),
      const Radius.circular(16),
    );
    var path = Path()..addRRect(rect);
    if (tailLeft) {
      final cy = size.height / 2;
      path
        ..moveTo(left + 1, cy - 8)
        ..lineTo(0, cy + 2)
        ..lineTo(left + 1, cy + 8)
        ..close();
    }
    if (tailDown) {
      // Merge the tail into the outline so no border line crosses its base.
      final cx = size.width / 2;
      final base = size.height - bottom - 2;
      path = Path.combine(
        PathOperation.union,
        path,
        Path()
          ..moveTo(cx - 11, base)
          ..lineTo(cx, size.height)
          ..lineTo(cx + 11, base)
          ..close(),
      );
    }
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.tailLeft != tailLeft || old.tailDown != tailDown;
}

/// Character + speech bubble row, used in onboarding and exercises.
class CharacterSays extends StatelessWidget {
  const CharacterSays({
    super.key,
    required this.child,
    this.characterKey = 'mascot',
    this.pose = Pose.talk,
    this.size = 96,
  });

  final Widget child;
  final String characterKey;
  final Pose pose;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        CharacterImage(characterKey: characterKey, pose: pose, size: size),
        const SizedBox(width: 6),
        Flexible(
          child: Padding(
            padding: EdgeInsets.only(bottom: size * 0.25),
            child: SpeechBubble(child: child),
          ),
        ),
      ],
    );
  }
}

class BubbleText extends StatelessWidget {
  const BubbleText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    ),
  );
}

/// A big character standing on the ground with a speech bubble above it, as
/// on full-screen moments (onboarding, "Let's fix some mistakes").
class BigCharacterSays extends StatelessWidget {
  const BigCharacterSays({
    super.key,
    required this.text,
    this.characterKey = 'mascot',
    this.pose = Pose.talk,
    this.size = 180,
  });

  final String text;
  final String characterKey;
  final Pose pose;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SpeechBubble(tailDown: true, child: BubbleText(text)),
            const SizedBox(height: 12),
            OnGround(
              shadowWidth: size * 2 / 3,
              child: CharacterImage(
                characterKey: characterKey,
                pose: pose,
                size: size,
              ),
            ),
            const SizedBox(height: 9),
          ],
        ),
      ),
    );
  }
}

/// Comic-style dialogue box: a rounded white box with a dark outline, a
/// curved tail at its bottom left pointing down at the speaker, and a
/// halftone (dotted) drop shadow to the bottom right.
class DialogueBubble extends StatelessWidget {
  const DialogueBubble({super.key, required this.child});

  final Widget child;

  static const tail = 16.0; // how far the tail hangs below the box
  static const shadow = 8.0; // shadow offset, right and down

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _DialoguePainter(),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16 + shadow, 12 + tail),
      child: child,
    ),
  );
}

class _DialoguePainter extends CustomPainter {
  const _DialoguePainter();

  /// The box and its tail, in a box of [size] (shadow and tail excluded).
  static Path _outline(Size size) {
    final w = size.width - DialogueBubble.shadow;
    final h = size.height - DialogueBubble.tail;
    const t = DialogueBubble.tail;
    final box = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, w, h),
          const Radius.circular(14),
        ),
      );
    // Base on the bottom edge near the left corner; tip down and to the left.
    const x0 = 26.0, x1 = 44.0, tipX = 12.0;
    final tail = Path()
      ..moveTo(x0, h - 2)
      ..quadraticBezierTo(x0 - 2, h + t * 0.6, tipX, h + t)
      ..quadraticBezierTo(x0 + 10, h + t * 0.7, x1, h - 2)
      ..close();
    return Path.combine(PathOperation.union, box, tail);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _outline(size);
    const s = DialogueBubble.shadow;

    // Dotted shadow, then a thin solid edge right behind the box.
    final shade = path.shift(const Offset(s, s));
    canvas.save();
    canvas.clipPath(shade);
    final dot = Paint()..color = AppColors.ink.withValues(alpha: 0.55);
    const step = 3.6;
    for (var y = 0.0; y < size.height + s; y += step) {
      final odd = (y / step).round().isOdd;
      for (var x = odd ? step / 2 : 0.0; x < size.width + s; x += step) {
        canvas.drawCircle(Offset(x, y), 0.9, dot);
      }
    }
    canvas.restore();
    canvas.drawPath(
      path.shift(const Offset(2.5, 2.5)),
      Paint()..color = AppColors.ink,
    );

    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_DialoguePainter old) => false;
}
