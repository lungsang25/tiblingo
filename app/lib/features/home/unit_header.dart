import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/duo_button.dart';

/// The sticky coloured card at the top of the path ("SECTION 1, UNIT 1").
class UnitHeader extends StatelessWidget {
  const UnitHeader({
    super.key,
    required this.section,
    required this.unit,
    required this.onGuidebook,
  });

  final CourseSection section;
  final CourseUnit unit;
  final VoidCallback onGuidebook;

  @override
  Widget build(BuildContext context) {
    final color = parseHex(unit.color);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: darken(color, 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.only(bottom: 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${section.title.toUpperCase()}, UNIT ${unit.order}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    unit.title,
                    key: const Key('unit-header-title'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 19,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 2,
              height: 40,
              color: Colors.white.withValues(alpha: 0.25),
            ),
            IconButton(
              tooltip: 'Guidebook',
              icon: const Icon(
                Icons.menu_book_rounded,
                color: Colors.white,
                size: 28,
              ),
              onPressed: onGuidebook,
            ),
          ],
        ),
      ),
    );
  }
}

class UnitDivider extends StatelessWidget {
  const UnitDivider({super.key, required this.title});

  static const double height = 90;
  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            const Expanded(child: Divider(thickness: 2)),
            Flexible(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.faint,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const Expanded(child: Divider(thickness: 2)),
          ],
        ),
      ),
    );
  }
}

/// Card shown for a section the learner hasn't reached yet (Duolingo's locked Section 2).
class LockedSectionCard extends StatelessWidget {
  const LockedSectionCard({
    super.key,
    required this.section,
    this.upNext = false,
    this.onJump,
  });

  final CourseSection section;

  /// The next section on the path: shows the "UP NEXT" box above its title.
  final bool upNext;

  /// Opens the jump-ahead test; null when this section can't be jumped to.
  final VoidCallback? onJump;

  @override
  Widget build(BuildContext context) {
    final locked = section.locked;
    return Container(
      key: Key('section-card-${section.order}'),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.snow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (upNext) ...[
            Center(
              child: Container(
                key: const Key('up-next'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.lockedDark, width: 2),
                ),
                child: const Text(
                  'UP NEXT',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                locked ? Icons.lock_rounded : Icons.hourglass_top_rounded,
                color: AppColors.lockedDark,
                size: 30,
              ),
              const SizedBox(width: 8),
              Text(
                section.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            section.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.faint,
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          if (onJump != null)
            DuoButton(
              key: Key('section-jump-${section.order}'),
              label: 'Jump here?',
              style: DuoButtonStyle.secondary,
              onPressed: onJump,
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.locked,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                locked
                    ? 'FINISH SECTION ${section.order - 1} TO UNLOCK'
                    : 'COMING SOON',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.faint,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
