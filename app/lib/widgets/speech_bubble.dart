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
