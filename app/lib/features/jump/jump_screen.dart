import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/characters.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/character_image.dart';
import '../../widgets/duo_button.dart';
import '../../widgets/tibetan_flag.dart';
import '../lesson/session_screen.dart';

/// Units a learner can jump to from the home path: every unit after the one
/// holding their current lesson ([from]). The test covers [from] up to the
/// unit before the target.
({CourseUnit from, List<CourseUnit> targets})? jumpTargets(Course course) {
  final units = [
    for (final s in course.sections)
      if (!s.locked)
        for (final u in s.units)
          if (u.lessons.isNotEmpty) u,
  ];
  final i = units.indexWhere(
    (u) => u.lessons.any((l) => l.id == course.currentLessonId),
  );
  if (i < 0 || i + 1 >= units.length) return null;
  return (from: units[i], targets: units.sublist(i + 1));
}

/// The locked section a learner can jump to: the one right after the section
/// holding their current lesson. The test covers [from] to that section's end.
({CourseUnit from, CourseSection section})? sectionJumpTarget(Course course) {
  final sections = course.sections;
  for (var i = 0; i + 1 < sections.length; i++) {
    final next = sections[i + 1];
    if (sections[i].locked || !next.locked) continue;
    final from = sections[i].units
        .where((u) => u.lessons.any((l) => l.id == course.currentLessonId))
        .firstOrNull;
    if (from == null || next.units.isEmpty) return null;
    return (from: from, section: next);
  }
  return null;
}

/// "Jump ahead to Unit N" (or "Section N") invitation, opened from the path's
/// JUMP HERE node or a locked section's card.
class JumpScreen extends ConsumerWidget {
  const JumpScreen({super.key, this.unitId, this.sectionId});

  final int? unitId;
  final int? sectionId;

  ({String label, Color color, JumpSpec spec})? _target(Course course) {
    if (sectionId != null) {
      final jump = sectionJumpTarget(course);
      if (jump == null || jump.section.id != sectionId) return null;
      final first = jump.section.units.first;
      final label = 'Section ${jump.section.order}';
      return (
        label: label,
        color: parseHex(first.color),
        spec: JumpSpec(
          unitId: first.id,
          unitOrder: first.order,
          fromOrder: jump.from.order,
          sectionId: jump.section.id,
          sectionOrder: jump.section.order,
        ),
      );
    }
    final jump = jumpTargets(course);
    final unit = jump?.targets.where((u) => u.id == unitId).firstOrNull;
    if (jump == null || unit == null) return null;
    return (
      label: 'Unit ${unit.order}',
      color: parseHex(unit.color),
      spec: JumpSpec(
        unitId: unit.id,
        unitOrder: unit.order,
        fromOrder: jump.from.order,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = ref.watch(courseProvider).value;
    final target = course == null ? null : _target(course);
    void close() => context.canPop() ? context.pop() : context.go('/home');
    return Scaffold(
      body: SafeArea(
        child: course == null
            ? const Center(child: CircularProgressIndicator())
            : target == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: DuoButton(label: 'Back to the path', onPressed: close),
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.faint,
                          size: 30,
                        ),
                        onPressed: close,
                      ),
                    ),
                    const Spacer(),
                    JumpBadge(label: target.label, color: target.color),
                    const SizedBox(height: 24),
                    CharacterImage(
                      characterKey: mascot.key,
                      pose: Pose.wave,
                      size: 210,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Jump ahead to ${target.label} and increase '
                      'your Tiblingo Score!',
                      key: const Key('jump-title'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        height: 1.25,
                      ),
                    ),
                    const Spacer(flex: 2),
                    DuoButton(
                      key: const Key('jump-start'),
                      label: 'Start test',
                      color: target.color,
                      onPressed: () => context.pushReplacement(
                        '/session/jump',
                        extra: target.spec,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DuoButton(
                      key: const Key('jump-not-now'),
                      label: 'Not now',
                      style: DuoButtonStyle.ghost,
                      color: AppColors.muted,
                      onPressed: close,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Tibetan flag with the unit or section to its right.
class JumpBadge extends StatelessWidget {
  const JumpBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const TibetanFlag(width: 56),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
            border: Border(bottom: BorderSide(color: darken(color), width: 4)),
          ),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
  }
}
