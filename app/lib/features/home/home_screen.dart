import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/characters.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../data/repository.dart';
import '../../widgets/character_image.dart';
import '../../widgets/duo_button.dart';
import '../../widgets/ground_shadow.dart';
import '../auth/auth_controller.dart';
import '../jump/jump_screen.dart';
import 'path_node.dart';
import 'unit_header.dart';

const _nodeSpacing = 120.0;
const _pathPadding = 40.0;
const _headerSpace = 104.0;
// Horizontal zig-zag of the path, as a fraction of the amplitude.
const _wave = [0.0, 0.55, 0.85, 0.55, 0.0, -0.55, -0.85, -0.55];

double _unitHeight(CourseUnit u) =>
    u.lessons.length * _nodeSpacing + _pathPadding;

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scroll = ScrollController();
  final _visibleUnit = ValueNotifier<int>(0);
  int? _scrolledToLesson;
  List<double> _unitStarts = const [];

  /// A haptic tick when scrolling moves the sticky header to another unit,
  /// like Duolingo's path. Selection feedback, which Apple's guidelines give
  /// for moving through discrete steps: a crisp tick on iOS
  /// (UISelectionFeedbackGenerator), a light clock tick on Android. Not during
  /// the app's own scroll to the current lesson, and at most once per
  /// [_cueGap] so hovering on a boundary doesn't stutter. No sound.
  bool _autoScrolling = false;
  Duration? _lastCue; // frame time of the last cue
  static const _cueGap = Duration(milliseconds: 600);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _visibleUnit.dispose();
    super.dispose();
  }

  void _onScroll() {
    final y = _scroll.offset + 60;
    var idx = 0;
    for (var i = 0; i < _unitStarts.length; i++) {
      if (_unitStarts[i] - _headerSpace <= y) idx = i;
    }
    if (idx == _visibleUnit.value) return;
    _visibleUnit.value = idx;
    // Time of the latest frame: readable mid-gesture, and fake in tests.
    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final last = _lastCue;
    if (_autoScrolling || (last != null && now - last < _cueGap)) return;
    _lastCue = now;
    HapticFeedback.selectionClick();
  }

  List<(CourseSection, CourseUnit)> _pathUnits(Course course) => [
    for (final s in course.sections)
      if (!s.locked && s.hasContent)
        for (final u in s.units)
          if (u.lessons.isNotEmpty) (s, u),
  ];

  void _scrollToCurrent(
    Course course,
    List<(CourseSection, CourseUnit)> units,
  ) {
    final current = course.currentLessonId;
    if (current == null || _scrolledToLesson == current) return;
    _scrolledToLesson = current;
    for (var i = 0; i < units.length; i++) {
      final j = units[i].$2.lessons.indexWhere((l) => l.id == current);
      if (j >= 0) {
        final y = _unitStarts[i] + j * _nodeSpacing;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_scroll.hasClients) return;
          final target = (y - _scroll.position.viewportDimension * 0.4).clamp(
            0.0,
            _scroll.position.maxScrollExtent,
          );
          _autoScrolling = true;
          _scroll
              .animateTo(
                target,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
              )
              .whenComplete(() => _autoScrolling = false);
        });
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(courseProvider);
    return course.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _ErrorRetry(
        message: e.toString(),
        onRetry: () => ref.invalidate(courseProvider),
      ),
      data: (course) {
        final units = _pathUnits(course);
        final starts = <double>[];
        var y = _headerSpace;
        for (var i = 0; i < units.length; i++) {
          if (i > 0) y += UnitDivider.height;
          starts.add(y);
          y += _unitHeight(units[i].$2);
        }
        _unitStarts = starts;
        _scrollToCurrent(course, units);
        final jumpUnitIds = {
          for (final u in jumpTargets(course)?.targets ?? <CourseUnit>[]) u.id,
        };
        final laterSections = course.sections
            .where((s) => s.locked || !s.hasContent)
            .toList();
        final jumpSection = sectionJumpTarget(course)?.section;

        return RefreshIndicator(
          onRefresh: () => ref.refresh(courseProvider.future),
          child: Stack(
            children: [
              SingleChildScrollView(
                key: const Key('home-path'),
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: _headerSpace),
                    for (var i = 0; i < units.length; i++) ...[
                      if (i > 0) UnitDivider(title: units[i].$2.title),
                      _UnitPath(
                        section: units[i].$1,
                        unit: units[i].$2,
                        mirrored: i.isOdd,
                        jumpHere: jumpUnitIds.contains(units[i].$2.id),
                        onNodeTap: (lesson, key) =>
                            jumpUnitIds.contains(units[i].$2.id) &&
                                lesson == units[i].$2.lessons.first
                            ? context.push('/jump/${units[i].$2.id}')
                            : _openPopover(units[i].$2, lesson, key),
                      ),
                    ],
                    for (final s in laterSections) ...[
                      const SizedBox(height: 24),
                      LockedSectionCard(
                        section: s,
                        upNext: s == laterSections.first,
                        onJump: s == jumpSection
                            ? () => context.push('/jump/section/${s.id}')
                            : null,
                      ),
                    ],
                    const SizedBox(height: 48),
                  ],
                ),
              ),
              if (units.isNotEmpty)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    // White strip so path nodes don't peek above the sticky header.
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: ValueListenableBuilder<int>(
                      valueListenable: _visibleUnit,
                      builder: (context, idx, _) {
                        final (section, unit) =
                            units[idx.clamp(0, units.length - 1)];
                        return UnitHeader(
                          section: section,
                          unit: unit,
                          onGuidebook: () =>
                              context.push('/guidebook', extra: unit),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openPopover(
    CourseUnit unit,
    LessonNode lesson,
    GlobalKey nodeKey,
  ) async {
    final box = nodeKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final origin = box.localToGlobal(Offset.zero);
    final nodeCenterX = origin.dx + box.size.width / 2;
    final top = origin.dy + box.size.height - 6;
    final color = parseHex(unit.color);
    final index = unit.lessons.indexOf(lesson);

    final start = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (ctx, _, _) => _NodePopover(
        top: top,
        arrowX: nodeCenterX,
        unit: unit,
        lesson: lesson,
        index: index,
        color: color,
      ),
      transitionBuilder: (ctx, anim, _, child) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween(begin: 0.95, end: 1.0).animate(anim),
          child: child,
        ),
      ),
    );
    if (start == true && mounted) await _start(lesson);
  }

  Future<void> _start(LessonNode lesson) async {
    if (lesson.kind == 'chest') {
      await _openChest(lesson);
      return;
    }
    final hearts = ref.read(authControllerProvider).value?.stats.hearts ?? 0;
    if (hearts <= 0) {
      await showOutOfHeartsSheet(context);
      return;
    }
    if (mounted) context.push('/lesson/${lesson.id}');
  }

  Future<void> _openChest(LessonNode lesson) async {
    try {
      final reward = await ref
          .read(repositoryProvider)
          .completeLesson(lesson.id, correct: 0, total: 0, durationSec: 0);
      ref.read(authControllerProvider.notifier).applyStats(reward.stats);
      refreshProgress(ref);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TreasureChest(status: NodeStatus.completed, size: 110),
              const SizedBox(height: 12),
              Text(
                'You found ${reward.gemsEarned} gems!',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.diamond_rounded, color: AppColors.blue),
                  const SizedBox(width: 6),
                  Text(
                    '${reward.stats.gems}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.blue,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              DuoButton(label: 'Continue', onPressed: () => Navigator.pop(ctx)),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }
}

Future<void> showOutOfHeartsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CharacterImage(characterKey: mascot.key, pose: Pose.sad, size: 120),
            const SizedBox(height: 12),
            const Text(
              'You ran out of hearts!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Hearts refill tomorrow — or practice now to earn one back.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            DuoButton(
              label: 'Practice to earn hearts',
              style: DuoButtonStyle.blue,
              onPressed: () {
                Navigator.pop(ctx);
                context.push('/session/practice');
              },
            ),
            DuoButton(
              label: 'No thanks',
              style: DuoButtonStyle.ghost,
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    ),
  );
}

class _UnitPath extends StatelessWidget {
  _UnitPath({
    required this.section,
    required this.unit,
    required this.mirrored,
    required this.onNodeTap,
    this.jumpHere = false,
  }) : _keys = [for (final _ in unit.lessons) GlobalKey()];

  final CourseSection section;
  final CourseUnit unit;
  final bool mirrored;

  /// A later unit the learner can jump to: its first node says JUMP HERE?
  final bool jumpHere;
  final void Function(LessonNode lesson, GlobalKey key) onNodeTap;
  final List<GlobalKey> _keys;

  @override
  Widget build(BuildContext context) {
    final color = parseHex(unit.color);
    return SizedBox(
      height: _unitHeight(unit),
      child: LayoutBuilder(
        builder: (context, c) {
          final mid = c.maxWidth / 2;
          final amp = (c.maxWidth * 0.22).clamp(50.0, 110.0);
          final sign = mirrored ? -1.0 : 1.0;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Unit host stands on the side opposite the path's bulge.
              Positioned(
                top: _nodeSpacing * 1.4,
                left: mirrored
                    ? null
                    : (mid + 0.55 * amp - 180).clamp(0.0, mid),
                right: mirrored
                    ? (mid + 0.55 * amp - 180).clamp(0.0, mid)
                    : null,
                child: OnGround(
                  shadowWidth: 90,
                  child: CharacterImage(
                    characterKey: unit.characterKey,
                    size: 130,
                  ),
                ),
              ),
              for (final (j, lesson) in unit.lessons.indexed)
                Positioned(
                  top: _pathPadding / 2 + j * _nodeSpacing,
                  left: mid + sign * _wave[j % _wave.length] * amp - 55,
                  child: KeyedSubtree(
                    key: _keys[j],
                    child: PathNode(
                      lesson: lesson,
                      unitColor: color,
                      jumpHere: jumpHere && j == 0,
                      onTap: () => onNodeTap(lesson, _keys[j]),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _NodePopover extends StatelessWidget {
  const _NodePopover({
    required this.top,
    required this.arrowX,
    required this.unit,
    required this.lesson,
    required this.index,
    required this.color,
  });

  final double top;
  final double arrowX;
  final CourseUnit unit;
  final LessonNode lesson;
  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final locked = lesson.status == NodeStatus.locked;
    final completed = lesson.status == NodeStatus.completed;
    final bg = locked ? AppColors.snow : color;
    final fg = locked ? AppColors.faint : Colors.white;
    final (String label, String body) = switch (lesson.kind) {
      _ when locked => ('Locked', 'Complete all levels above to unlock this!'),
      'chest' => (
        completed ? 'Opened' : 'Open chest',
        completed
            ? 'You already opened this chest.'
            : 'A treasure chest full of gems!',
      ),
      _ when completed => (
        'Review +${lesson.xpReward} XP',
        'Level ${index + 1} of ${unit.lessons.length} · completed',
      ),
      // A node played in sessions: say which session is next.
      _ when lesson.sessions > 1 => (
        'Start +${lesson.xpReward} XP',
        'Session ${lesson.sessionsDone + 1} of ${lesson.sessions}',
      ),
      _ => (
        'Start +${lesson.xpReward} XP',
        'Level ${index + 1} of ${unit.lessons.length}',
      ),
    };
    final width = MediaQuery.sizeOf(context).width;
    return Stack(
      children: [
        Positioned(
          top: top,
          left: (arrowX - 10).clamp(24.0, width - 44),
          child: CustomPaint(
            size: const Size(20, 10),
            painter: _ArrowPainter(bg, locked),
          ),
        ),
        Positioned(
          top: top + 9,
          left: 16,
          right: 16,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16),
                border: locked
                    ? Border.all(color: AppColors.border, width: 2)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    unit.title,
                    style: TextStyle(
                      color: locked ? AppColors.muted : fg,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  DuoButton(
                    key: const Key('popover-start'),
                    label: label,
                    style: DuoButtonStyle.white,
                    color: color,
                    onPressed: locked || (lesson.kind == 'chest' && completed)
                        ? null
                        : () => Navigator.pop(context, true),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.color, this.outlined);

  final Color color;
  final bool outlined;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    if (outlined) {
      canvas.drawPath(
        Path()
          ..moveTo(0, size.height)
          ..lineTo(size.width / 2, 0)
          ..lineTo(size.width, size.height),
        Paint()
          ..color = AppColors.border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.color != color;
}

class _ErrorRetry extends StatelessWidget {
  const _ErrorRetry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CharacterImage(characterKey: mascot.key, pose: Pose.sad, size: 120),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            DuoButton(label: 'Try again', onPressed: onRetry, expand: false),
          ],
        ),
      ),
    );
  }
}
