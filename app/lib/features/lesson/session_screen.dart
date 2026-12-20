import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/audio_clips.dart';
import '../../core/characters.dart';
import '../../core/media.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../data/repository.dart';
import '../../widgets/character_image.dart';
import '../../widgets/duo_button.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/speech_bubble.dart';
import '../auth/auth_controller.dart';
import '../jump/jump_result_screen.dart';
import 'exercise_views.dart';

/// What the player is running.
sealed class SessionSpec {
  const SessionSpec();

  String get returnTo;
  bool get usesHearts => false;
}

class LessonSpec extends SessionSpec {
  const LessonSpec(this.lessonId);

  final int lessonId;

  @override
  String get returnTo => '/home';

  @override
  bool get usesHearts => true;
}

class PracticeSpec extends SessionSpec {
  const PracticeSpec(this.mode);

  final String mode; // mixed | mistakes

  @override
  String get returnTo => '/practice';
}

class LettersSpec extends SessionSpec {
  const LettersSpec();

  @override
  String get returnTo => '/letters';
}

/// Test for jumping ahead from unit [fromOrder] to unit [unitOrder], or to a
/// whole section when [sectionId] is set ([unitId] is then its first unit).
class JumpSpec extends SessionSpec {
  const JumpSpec({
    required this.unitId,
    required this.unitOrder,
    required this.fromOrder,
    this.sectionId,
    this.sectionOrder,
  });

  final int unitId;
  final int unitOrder;
  final int fromOrder;
  final int? sectionId;
  final int? sectionOrder;

  @override
  String get returnTo => '/home';
}

/// Shown on the lesson-complete screen.
class CompletionResult {
  const CompletionResult({
    required this.title,
    required this.xp,
    required this.gems,
    required this.accuracy,
    required this.duration,
    required this.characterKey,
    required this.returnTo,
    this.allHardCorrect = false,
  });

  final String title;
  final int xp;
  final int gems;
  final double accuracy;
  final Duration duration;
  final String characterKey;
  final String returnTo;

  /// Every hard exercise was right first try: shows the "Perfect!" screen.
  final bool allHardCorrect;
}

class _Loaded {
  const _Loaded(this.exercises, this.characterKey, [this.maxMistakes]);

  final List<Exercise> exercises;
  final String characterKey;
  final int? maxMistakes;
}

enum _Phase { answering, correct, wrong, skipped }

/// A full-screen yak page with CONTINUE (`cheer_before` / `cheer_after`).
typedef _Cheer = ({String text, Pose pose});

const _praises = ['Awesome!', 'Nicely done!', 'Great job!', 'Amazing!'];

/// Exercise types that need the learner to listen.
const _listeningTypes = {'listen_tap', 'listen_match', 'listen_select'};

final _rng = Random();

class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({super.key, required this.spec});

  final SessionSpec spec;

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  late final Future<_Loaded> _load = _fetch();

  /// Feedback sounds for Check, loaded up front so they play instantly.
  final _sfx = AudioClips()
    ..preload([Media.sfx('correct'), Media.sfx('wrong')]);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _clock.stop,
      onShow: _resumeClock,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _sfx.dispose();
    super.dispose();
  }

  /// Time spent in the session: starts once it has loaded and pauses while
  /// the app is in the background.
  final _clock = Stopwatch();
  late final AppLifecycleListener _lifecycle;
  bool _loaded = false;

  void _resumeClock() {
    if (_loaded) _clock.start();
  }

  List<Exercise> _queue = [];

  /// Pages for the progress bar.
  int _total = 0;

  /// Listening pages skipped without ever being answered: not scored. A page
  /// already missed stays in the score, so skipping can't erase a mistake.
  final Set<Exercise> _unscored = Set.identity();

  /// Pages counted for accuracy and the perfect-lesson bonus.
  int get _scored => _position.length - _unscored.length;
  int _done = 0;
  int _attempt = 0;
  String _characterKey = 'mascot';
  final Set<int> _wrongOnce = {};
  final Set<int> _rightFirstTry = {};
  final Map<int, bool> _letterResults = {};
  int _hearts = 5;
  int _heartsLost = 0;

  /// Missed exercises waiting to be re-asked. They come back, after the
  /// "Let's fix some mistakes" screen, at a `fix_mistakes_after` checkpoint
  /// or when the rest of the session runs out.
  final List<Exercise> _missed = [];

  /// Exercises queued as re-asks (by identity; ids can repeat in practice).
  final Set<Exercise> _retries = Set.identity();

  /// Each exercise's place in the session as loaded.
  final Map<Exercise, int> _position = Map.identity();

  /// Places of the `fix_mistakes_after` exercises not yet passed, ascending.
  /// Kept by place so a checkpoint still counts when its page is skipped
  /// (e.g. a listening page after CAN'T LISTEN NOW).
  final List<int> _checkpoints = [];

  /// Showing the "Let's fix some mistakes" screen before the re-asks.
  bool _fixIntro = false;

  /// Yak screens not yet shown, as (place, cheer), ascending: one shows
  /// before the first page whose place is past its own. `cheer_after` on page
  /// i sits at i, `cheer_before` at i - 1. Kept by place so a cheer still
  /// shows when its page is skipped.
  final List<(int, _Cheer)> _cheers = [];

  /// The yak's cheer screen now showing, if any.
  _Cheer? _cheer;

  /// The cheer is the last screen: its Continue completes the session.
  bool _finishAfterCheer = false;

  /// Mistakes left in a test (jump ahead); null for normal sessions. Tests
  /// don't re-ask missed questions.
  int? _lives;
  String? _answer;
  _Phase _phase = _Phase.answering;
  String _praise = _praises.first;
  bool _submitting = false;

  Future<_Loaded> _fetch() async {
    final repo = ref.read(repositoryProvider);
    final _Loaded loaded = switch (widget.spec) {
      LessonSpec(:final lessonId) =>
        await repo
            .lesson(lessonId)
            .then((l) => _Loaded(l.exercises, l.characterKey)),
      PracticeSpec(:final mode) =>
        await repo
            .practiceSession(mode)
            .then((s) => _Loaded(s.exercises, 'mascot')),
      LettersSpec() => await repo.lettersSession().then(
        (s) => _Loaded(s.exercises, 'mascot'),
      ),
      JumpSpec(:final unitId, :final sectionId) =>
        await repo
            .jumpSession(unitId, sectionId: sectionId)
            .then((s) => _Loaded(s.exercises, 'mascot', s.maxMistakes)),
    };
    _queue = [...loaded.exercises];
    for (final (i, e) in _queue.indexed) {
      _position[e] = i;
      if (e.payload['fix_mistakes_after'] == true) _checkpoints.add(i);
      if (widget.spec is LessonSpec) {
        final pose =
            Pose.values.asNameMap()[e.payload['cheer_pose']] ?? Pose.ready;
        final before = e.payload['cheer_before'];
        if (before is String) _cheers.add((i - 1, (text: before, pose: pose)));
        final after = e.payload['cheer_after'];
        if (after is String) _cheers.add((i, (text: after, pose: pose)));
      }
    }
    _cheer = _takeCheer(
      0,
    ); // a cheer_before on the first page opens the session
    _lives = loaded.maxMistakes;
    _total = _queue.length;
    _characterKey = loaded.characterKey;
    _hearts = ref.read(authControllerProvider).value?.stats.hearts ?? 5;
    _loaded = true;
    const away = {
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.detached,
    };
    if (!away.contains(WidgetsBinding.instance.lifecycleState)) _clock.start();
    return loaded;
  }

  Exercise get _current => _queue.first;

  void _check() {
    final ok = _answer == expectedAnswer(_current);
    _sfx.play(Media.sfx(ok ? 'correct' : 'wrong'));
    final id = _current.id;
    setState(() {
      if (ok) {
        _phase = _Phase.correct;
        _praise = _praises[_rng.nextInt(_praises.length)];
        if (!_wrongOnce.contains(id)) _rightFirstTry.add(id);
        _done++;
      } else {
        _phase = _Phase.wrong;
        _wrongOnce.add(id);
        if (_lives != null) {
          _lives = _lives! - 1;
          _done++; // tests move on instead of re-asking
        }
        // Fixing a mistake costs no heart ("No hearts needed!").
        if (widget.spec.usesHearts && !_retries.contains(_current)) {
          _hearts = (_hearts - 1).clamp(0, 99);
          _heartsLost++;
        }
      }
      final letterId = _current.payload['letter_id'];
      if (letterId is int) _letterResults.putIfAbsent(letterId, () => ok);
    });
  }

  /// A page with no Check (`match`) was finished: count it and move on.
  /// Mistakes made while matching cost no hearts and aren't re-asked.
  void _solved(bool firstTry) {
    if (_phase != _Phase.answering) return;
    final id = _current.id;
    setState(() {
      _phase = _Phase.correct;
      if (firstTry && !_wrongOnce.contains(id)) _rightFirstTry.add(id);
      _done++;
    });
    _continue();
  }

  Future<void> _continue() async {
    final wasWrong = _phase == _Phase.wrong;
    if (widget.spec.usesHearts && _hearts <= 0) {
      await _outOfHearts();
      return;
    }
    // Duolingo re-asks missed questions (but not in tests).
    final missedNow = wasWrong && _lives == null;
    if (_lives == 0 || (_queue.length == 1 && !missedNow && _missed.isEmpty)) {
      if (_lives != 0 && _cheerBeforeFinish()) return;
      await _finish(); // keep the last exercise on screen while submitting
      return;
    }
    final ex = _queue.removeAt(0);
    final wasRetry = _retries.contains(ex);
    if (missedNow) _missed.add(ex);
    final checkpoint = _passedCheckpoint();
    var intro = false;
    if (_missed.isNotEmpty) {
      if (wasRetry) {
        // Missed again while fixing: ask once more when this round ends.
        final roundOver = _queue.isEmpty || !_retries.contains(_queue.first);
        if (roundOver) _queueMissed();
      } else if (_queue.isEmpty || checkpoint) {
        _queueMissed();
        intro = true;
      }
    }
    final cheer = intro ? null : _cheerBeforeNext();
    setState(() {
      _fixIntro = intro;
      _cheer = cheer;
      _phase = _Phase.answering;
      _answer = null;
      _attempt++;
    });
  }

  /// Consumes the cheers placed before [place]; returns the latest of them.
  _Cheer? _takeCheer(int place) {
    _Cheer? cheer;
    while (_cheers.isNotEmpty && _cheers.first.$1 < place) {
      cheer = _cheers.removeAt(0).$2;
    }
    return cheer;
  }

  /// The cheer due before the next page. Waits while re-asks are coming, so
  /// it always follows the fixed mistakes.
  _Cheer? _cheerBeforeNext() {
    if (_queue.isEmpty || _retries.contains(_queue.first)) return null;
    return _takeCheer(_position[_queue.first]!);
  }

  /// Shows a cheer due at the end of the session. False if there is none.
  bool _cheerBeforeFinish() {
    final cheer = _takeCheer(_position.length);
    if (cheer == null) return false;
    setState(() {
      _fixIntro = false;
      _cheer = cheer;
      _finishAfterCheer = true;
    });
    return true;
  }

  void _leaveCheer() {
    if (_finishAfterCheer) {
      _finish(); // keeps the cheer on screen while submitting
    } else {
      setState(() => _cheer = null);
    }
  }

  /// Whether the session just moved past a checkpoint: the next new exercise
  /// comes after it, or none is left. Consumes the checkpoints passed.
  bool _passedCheckpoint() {
    final next = _queue.where((e) => !_retries.contains(e)).firstOrNull;
    final nextPos = next == null ? _position.length : _position[next]!;
    var passed = false;
    while (_checkpoints.isNotEmpty && _checkpoints.first < nextPos) {
      _checkpoints.removeAt(0);
      passed = true;
    }
    return passed;
  }

  /// Puts the missed exercises at the front of the queue to be asked again.
  void _queueMissed() {
    _retries.addAll(_missed);
    _queue.insertAll(0, _missed);
    _missed.clear();
  }

  /// "Can't listen now" was confirmed: drop the listening exercises left in
  /// this lesson, with no penalty, and move on.
  Future<void> _continueWithoutListening() async {
    bool keep(Exercise e) => !_listeningTypes.contains(e.type);
    final rest = _queue.where(keep).toList();
    final dropped = [..._queue, ..._missed].where((e) => !keep(e)).toList();
    _unscored.addAll(dropped.where((e) => !_wrongOnce.contains(e.id)));
    _missed.retainWhere(keep);
    if (rest.isEmpty && _missed.isEmpty) {
      if (!_cheerBeforeFinish()) await _finish();
      return;
    }
    _queue = rest;
    // Skipping may jump past a checkpoint (or to the end): fix mistakes now.
    final checkpoint = _passedCheckpoint();
    final intro = _missed.isNotEmpty && (rest.isEmpty || checkpoint);
    if (intro) _queueMissed();
    final cheer = intro ? null : _cheerBeforeNext();
    setState(() {
      _fixIntro = intro;
      _cheer = cheer;
      _total -= dropped.length;
      _phase = _Phase.answering;
      _answer = null;
      _attempt++;
    });
  }

  List<int> get _mistakeIds => _wrongOnce.where((id) => id > 0).toList();

  /// The session had hard exercises and each was right on the first try.
  bool get _allHardCorrect {
    final hard = _position.keys.where((e) => e.payload['hard'] == true);
    return hard.isNotEmpty && hard.every((e) => _rightFirstTry.contains(e.id));
  }

  Future<void> _outOfHearts() async {
    final spec = widget.spec as LessonSpec;
    try {
      final reward = await ref
          .read(repositoryProvider)
          .completeLesson(
            spec.lessonId,
            correct: _rightFirstTry.length,
            total: _scored,
            durationSec: _clock.elapsed.inSeconds,
            heartsLost: _heartsLost,
            failed: true,
            mistakeIds: _mistakeIds,
          );
      ref.read(authControllerProvider.notifier).applyStats(reward.stats);
      refreshProgress(ref);
    } catch (_) {
      // Best effort; the learner is leaving the lesson either way.
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CharacterImage(
              characterKey: _characterKey,
              pose: Pose.sad,
              size: 120,
            ),
            const SizedBox(height: 12),
            const Text(
              'You ran out of hearts!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Practice to earn hearts back, or try again tomorrow.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            DuoButton(label: 'Got it', onPressed: () => Navigator.pop(ctx)),
          ],
        ),
      ),
    );
    if (mounted) context.go('/home');
  }

  Future<void> _finish() async {
    setState(() => _submitting = true);
    final repo = ref.read(repositoryProvider);
    final duration = _clock.elapsed;
    if (widget.spec case final JumpSpec spec) {
      await _finishJump(spec, duration);
      return;
    }
    try {
      final Reward reward = switch (widget.spec) {
        LessonSpec(:final lessonId) => await repo.completeLesson(
          lessonId,
          correct: _rightFirstTry.length,
          total: _scored,
          durationSec: duration.inSeconds,
          heartsLost: _heartsLost,
          mistakeIds: _mistakeIds,
        ),
        PracticeSpec() => await repo.completePractice(
          correctIds: _rightFirstTry.where((id) => id > 0).toList(),
          mistakeIds: _mistakeIds,
          durationSec: duration.inSeconds,
        ),
        LettersSpec() => await repo.completeLetters([
          for (final e in _letterResults.entries) (e.key, e.value),
        ], duration.inSeconds),
        JumpSpec() => throw StateError('handled by _finishJump'),
      };
      ref.read(authControllerProvider.notifier).applyStats(reward.stats);
      refreshProgress(ref);
      if (!mounted) return;
      context.pushReplacement(
        '/complete',
        extra: CompletionResult(
          title: switch (widget.spec) {
            LessonSpec() => 'Lesson complete!',
            PracticeSpec() => 'Practice complete!',
            LettersSpec() => 'Letters practiced!',
            JumpSpec() => 'Test complete!', // handled by _finishJump
          },
          xp: reward.xpEarned,
          gems: reward.gemsEarned,
          accuracy: _scored == 0 ? 1 : _rightFirstTry.length / _scored,
          duration: duration,
          characterKey: _characterKey,
          returnTo: widget.spec.returnTo,
          allHardCorrect: widget.spec is LessonSpec && _allHardCorrect,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _finishJump(JumpSpec spec, Duration duration) async {
    try {
      final result = await ref
          .read(repositoryProvider)
          .completeJump(
            spec.unitId,
            sectionId: spec.sectionId,
            correct: _rightFirstTry.length,
            total: _scored,
            durationSec: duration.inSeconds,
            mistakeIds: _mistakeIds,
          );
      ref.read(authControllerProvider.notifier).applyStats(result.stats);
      refreshProgress(ref);
      if (!mounted) return;
      context.pushReplacement(
        '/jump-result',
        extra: JumpOutcome(
          passed: result.passed,
          xp: result.xpEarned,
          unitOrder: spec.unitOrder,
          fromOrder: spec.fromOrder,
          sectionOrder: spec.sectionOrder,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _confirmQuit() async {
    final quit = await showModalBottomSheet<bool>(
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
              CharacterImage(
                characterKey: _characterKey,
                pose: Pose.sad,
                size: 110,
              ),
              const SizedBox(height: 8),
              const Text(
                "Wait, don't go! You'll lose your progress if you quit now",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 20),
              DuoButton(
                label: 'Keep learning',
                style: DuoButtonStyle.blue,
                onPressed: () => Navigator.pop(ctx, false),
              ),
              DuoButton(
                label: 'End session',
                style: DuoButtonStyle.ghost,
                color: AppColors.red,
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (quit == true && mounted) context.go(widget.spec.returnTo);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit();
      },
      child: Scaffold(
        body: SafeArea(
          child: FutureBuilder<_Loaded>(
            future: _load,
            builder: (context, snap) {
              if (snap.hasError) {
                return _LoadError(
                  message: snap.error.toString(),
                  onBack: () => context.go(widget.spec.returnTo),
                );
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (_total == 0 && widget.spec is LessonSpec) {
                return _ComingUp(
                  onBack: () => context.go(widget.spec.returnTo),
                );
              }
              if (_total == 0) {
                return _LoadError(
                  message: 'Nothing to practice yet.',
                  onBack: () => context.go(widget.spec.returnTo),
                );
              }
              return Column(
                children: [
                  _TopBar(
                    progress: _finishAfterCheer ? 1 : _done / _total,
                    hearts: widget.spec.usesHearts ? _hearts : _lives,
                    onClose: _confirmQuit,
                  ),
                  if (_cheer case final cheer?) ...[
                    Expanded(
                      child: BigCharacterSays(
                        key: const Key('cheer'),
                        text: cheer.text,
                        characterKey: mascot.key,
                        pose: cheer.pose,
                        // The barbell makes this picture wide.
                        size: cheer.pose == Pose.lift ? 320 : 260,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: DuoButton(
                        key: const Key('continue'),
                        label: 'Continue',
                        onPressed: _submitting ? null : _leaveCheer,
                      ),
                    ),
                  ] else if (_fixIntro) ...[
                    Expanded(
                      child: BigCharacterSays(
                        key: const Key('fix-mistakes'),
                        text: "Let's fix some mistakes. No hearts needed!",
                        characterKey: mascot.key,
                        pose: Pose.pencil,
                        size: 220,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: DuoButton(
                        key: const Key('continue'),
                        label: 'Continue',
                        onPressed: () => setState(() => _fixIntro = false),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: ExerciseView(
                        key: ValueKey('${_current.id}-$_attempt'),
                        exercise: _current,
                        characterKey: _characterKey,
                        previousMistake: _retries.contains(_current),
                        locked: _phase != _Phase.answering,
                        correct: switch (_phase) {
                          _Phase.correct => true,
                          _Phase.wrong => false,
                          _ => null,
                        },
                        onChanged: (a) => setState(() => _answer = a),
                        onSolved: _solved,
                      ),
                    ),
                    // Self-checking pages have no Check, but a listening one
                    // still offers "Can't listen now" (with Check greyed out).
                    if (!ExerciseView.selfChecking.contains(_current.type) ||
                        (_listeningTypes.contains(_current.type) &&
                            (_phase == _Phase.answering ||
                                _phase == _Phase.skipped)))
                      _BottomPanel(
                        phase: _phase,
                        exercise: _current,
                        praise: _praise,
                        canCheck: _answer != null,
                        busy: _submitting,
                        onCheck: _check,
                        // A jump test must be answered in full to count.
                        onCantListen:
                            _lives == null &&
                                _listeningTypes.contains(_current.type)
                            ? () => setState(() => _phase = _Phase.skipped)
                            : null,
                        onUndoSkip: () =>
                            setState(() => _phase = _Phase.answering),
                        onSkipContinue: _continueWithoutListening,
                        onContinue: _continue,
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.progress,
    required this.hearts,
    required this.onClose,
  });

  final double progress;
  final int? hearts;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            key: const Key('session-close'),
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.faint,
              size: 30,
            ),
            onPressed: onClose,
          ),
          const SizedBox(width: 4),
          Expanded(child: DuoProgressBar(value: progress)),
          if (hearts != null) ...[
            const SizedBox(width: 14),
            const Icon(Icons.favorite_rounded, color: AppColors.red, size: 28),
            const SizedBox(width: 4),
            Text(
              '$hearts',
              style: const TextStyle(
                color: AppColors.red,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({
    required this.phase,
    required this.exercise,
    required this.praise,
    required this.canCheck,
    required this.busy,
    required this.onCheck,
    required this.onContinue,
    this.onCantListen,
    this.onUndoSkip,
    this.onSkipContinue,
  });

  final _Phase phase;
  final Exercise exercise;
  final String praise;
  final bool canCheck;
  final bool busy;
  final VoidCallback onCheck;
  final VoidCallback onContinue;
  final VoidCallback? onCantListen;
  final VoidCallback? onUndoSkip;
  final VoidCallback? onSkipContinue;

  @override
  Widget build(BuildContext context) {
    if (phase == _Phase.answering) {
      return Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border, width: 2)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onCantListen != null)
              TextButton(
                key: const Key('cant-listen'),
                onPressed: onCantListen,
                child: const Text(
                  "CAN'T LISTEN NOW",
                  style: TextStyle(
                    color: AppColors.faint,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            DuoButton(
              key: const Key('check'),
              label: 'Check',
              onPressed: canCheck ? onCheck : null,
            ),
          ],
        ),
      );
    }
    if (phase == _Phase.skipped) {
      return Container(
        key: const Key('skip-panel'),
        color: const Color(0xFFFFF5D3),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "We'll skip listening for this lesson.",
              style: TextStyle(
                color: Color(0xFFCD7900),
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 16),
            DuoButton(
              key: const Key('undo-skip'),
              label: 'Undo',
              style: DuoButtonStyle.outline,
              color: AppColors.gold,
              onPressed: onUndoSkip,
            ),
            const SizedBox(height: 12),
            DuoButton(
              key: const Key('continue'),
              label: 'Continue',
              color: AppColors.gold,
              loading: busy,
              onPressed: onSkipContinue,
            ),
          ],
        ),
      );
    }
    final ok = phase == _Phase.correct;
    final fg = ok ? AppColors.greenDark : AppColors.redDark;
    return Container(
      color: ok ? AppColors.greenLight : AppColors.redLight,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  ok ? Icons.check_rounded : Icons.close_rounded,
                  color: fg,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  ok ? praise : 'Correct answer:',
                  style: TextStyle(
                    color: fg,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          if (ok && exercise.meaningText != null) ...[
            const SizedBox(height: 6),
            Text(
              'Meaning: ${exercise.meaningText}',
              key: const Key('meaning'),
              style: TextStyle(
                color: fg,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (!ok) ...[
            const SizedBox(height: 6),
            Text(
              exercise.solutionText,
              style: exercise.solutionIsTibetan
                  ? tibetanStyle(size: 20, color: fg)
                  : TextStyle(
                      color: fg,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
            ),
          ],
          const SizedBox(height: 14),
          DuoButton(
            key: const Key('continue'),
            label: 'Continue',
            style: ok ? DuoButtonStyle.primary : DuoButtonStyle.red,
            color: ok ? AppColors.green : null,
            loading: busy,
            onPressed: onContinue,
          ),
        ],
      ),
    );
  }
}

/// A lesson whose pages aren't written yet: the yak says it's on its way.
class _ComingUp extends StatelessWidget {
  const _ComingUp({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('lesson-coming-up'),
    children: [
      const Expanded(
        child: BigCharacterSays(
          text: "Lesson coming up!\nWe're still writing this one.",
          characterKey: 'mascot',
          pose: Pose.pencil,
          size: 240,
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: DuoButton(
          key: const Key('coming-up-back'),
          label: 'Back to the path',
          onPressed: onBack,
        ),
      ),
    ],
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onBack});

  final String message;
  final VoidCallback onBack;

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
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            DuoButton(label: 'Go back', onPressed: onBack),
          ],
        ),
      ),
    );
  }
}
