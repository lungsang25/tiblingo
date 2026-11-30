import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/characters.dart';
import '../../core/theme.dart';
import '../../widgets/character_image.dart';
import '../../widgets/duo_button.dart';
import '../../widgets/tibetan_flag.dart';

/// Shown after a jump-ahead test.
class JumpOutcome {
  const JumpOutcome({
    required this.passed,
    required this.xp,
    required this.unitOrder,
    required this.fromOrder,
    this.sectionOrder,
  });

  final bool passed;
  final int xp;
  final int unitOrder;
  final int fromOrder;

  /// Set when the jump was to a whole section.
  final int? sectionOrder;

  String get targetLabel =>
      sectionOrder != null ? 'Section $sectionOrder' : 'Unit $unitOrder';
}

class JumpResultScreen extends StatelessWidget {
  const JumpResultScreen({super.key, required this.outcome});

  final JumpOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final passed = outcome.passed;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Spacer(),
              if (passed) ...[
                const TibetanFlag(width: 56),
                const SizedBox(height: 20),
              ],
              CharacterImage(
                characterKey: mascot.key,
                pose: passed ? Pose.happy : Pose.sad,
                size: 190,
              ),
              const SizedBox(height: 20),
              Text(
                passed
                    ? 'You jumped ahead to ${outcome.targetLabel}!'
                    : 'Not quite yet!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: passed ? AppColors.gold : AppColors.ink,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                passed
                    ? 'Great work! ${outcome.targetLabel} is unlocked.'
                    : 'Keep learning Unit ${outcome.fromOrder} to build your '
                          'skills, then try the test again.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (passed && outcome.xp > 0) ...[
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      color: AppColors.gold,
                      size: 30,
                    ),
                    Text(
                      '+${outcome.xp} XP',
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
              const Spacer(),
              DuoButton(
                key: const Key('jump-result-continue'),
                label: passed
                    ? 'Continue'
                    : 'Back to Unit ${outcome.fromOrder}',
                onPressed: () => context.go('/home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
