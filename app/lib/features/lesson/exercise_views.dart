import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/audio_clips.dart';
import '../../core/characters.dart';
import '../../core/media.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/character_image.dart';
import '../../widgets/option_tile.dart';
import '../../widgets/pressable.dart';
import '../../widgets/speech_bubble.dart';

/// Normalised answer string for comparison with [expectedAnswer].
typedef AnswerChanged = void Function(String? answer);

String expectedAnswer(Exercise e) {
  final a = e.payload['answer'];
  return a is List ? a.join('|') : a.toString();
}

/// Renders an exercise by type. Phase 2 adds new types here.
class ExerciseView extends StatelessWidget {
  const ExerciseView({
    super.key,
    required this.exercise,
    required this.characterKey,
    required this.locked,
    required this.onChanged,
    this.correct,
    this.previousMistake = false,
    this.onSolved,
  });

  final Exercise exercise;
  final String characterKey;
  final bool locked;
  final AnswerChanged onChanged;

  /// Result after Check (null while answering); colours the picked option.
  final bool? correct;

  /// A missed exercise asked again: shows "PREVIOUS MISTAKE" above the title.
  final bool previousMistake;

  /// Pages with no Check (`match`) call this once they're done; `firstTry`
  /// is false if the learner made any mistake on the way.
  final void Function(bool firstTry)? onSolved;

  /// Exercise types that finish by themselves, without Check.
  static const selfChecking = {'match', 'listen_match', 'letter_match'};

  @override
  Widget build(BuildContext context) => _PreviousMistake(
    show: previousMistake,
    child: LayoutBuilder(
      builder: (context, c) =>
          _Room(room: _Room.forHeight(c.maxHeight), child: _view()),
    ),
  );

  Widget _view() {
    return switch (exercise.type) {
      'select_meaning' => _SelectMeaning(
        correct: correct,
        exercise: exercise,
        characterKey: characterKey,
        locked: locked,
        onChanged: onChanged,
      ),
      'select_tibetan' => _SelectTibetan(
        correct: correct,
        exercise: exercise,
        locked: locked,
        onChanged: onChanged,
      ),
      'translate' => _Translate(
        exercise: exercise,
        characterKey: characterKey,
        locked: locked,
        onChanged: onChanged,
      ),
      'listen_tap' => _ListenTap(
        exercise: exercise,
        characterKey: characterKey,
        locked: locked,
        onChanged: onChanged,
      ),
      'translate_tap' || 'translate_to_bo' => _TranslateTap(
        exercise: exercise,
        characterKey: characterKey,
        locked: locked,
        onChanged: onChanged,
      ),
      'select_image' => _SelectImage(
        correct: correct,
        exercise: exercise,
        locked: locked,
        onChanged: onChanged,
      ),
      'select_translation' => _SelectTranslation(
        correct: correct,
        exercise: exercise,
        characterKey: characterKey,
        locked: locked,
        onChanged: onChanged,
      ),
      'fill_blank' => _FillBlank(
        correct: correct,
        exercise: exercise,
        characterKey: characterKey,
        locked: locked,
        onChanged: onChanged,
      ),
      'match' || 'listen_match' || 'letter_match' => _Match(
        exercise: exercise,
        locked: locked,
        onSolved: onSolved,
      ),
      'listen_select' => _ListenSelect(
        correct: correct,
        exercise: exercise,
        locked: locked,
        onChanged: onChanged,
      ),
      _ => Center(child: Text('Unsupported exercise: ${exercise.type}')),
    };
  }
}

/// How much height the exercise has, from 0 (a small phone) to 1 (roomy).
/// Pages shrink their character and big gaps by it ([fit]) so they fit the
/// screen without scrolling; on roomy screens they are full size.
class _Room extends InheritedWidget {
  const _Room({required this.room, required super.child});

  final double room;

  /// Full sizes from [roomy] up, smallest at [tight] and below.
  static const tight = 450.0, roomy = 700.0;

  static double forHeight(double height) => height.isFinite
      ? ((height - tight) / (roomy - tight)).clamp(0.0, 1.0)
      : 1.0;

  /// [full] on a roomy page, down to [small] on the tightest.
  static double fit(BuildContext context, double small, double full) {
    final room =
        context.dependOnInheritedWidgetOfExactType<_Room>()?.room ?? 1.0;
    return small + (full - small) * room;
  }

  @override
  bool updateShouldNotify(_Room old) => old.room != room;
}

/// Tells the exercise's [_Title] to show the "PREVIOUS MISTAKE" label.
class _PreviousMistake extends InheritedWidget {
  const _PreviousMistake({required this.show, required super.child});

  final bool show;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PreviousMistake>()?.show ??
      false;

  @override
  bool updateShouldNotify(_PreviousMistake old) => old.show != show;
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: _Room.fit(context, 6, 16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_PreviousMistake.of(context)) ...[
          const PreviousMistakeLabel(),
          const SizedBox(height: 10),
        ],
        Text(
          text,
          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

/// Repeat icon in a circle + "PREVIOUS MISTAKE", above a re-asked exercise.
class PreviousMistakeLabel extends StatelessWidget {
  const PreviousMistakeLabel({super.key});

  @override
  Widget build(BuildContext context) => Row(
    key: const Key('previous-mistake'),
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 28,
        height: 28,
        decoration: const BoxDecoration(
          color: AppColors.brand,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.repeat_rounded, color: Colors.white, size: 18),
      ),
      const SizedBox(width: 10),
      const Text(
        'PREVIOUS MISTAKE',
        style: TextStyle(
          color: AppColors.brand,
          fontSize: 16,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
    ],
  );
}

class _SelectMeaning extends StatefulWidget {
  const _SelectMeaning({
    this.correct,
    required this.exercise,
    required this.characterKey,
    required this.locked,
    required this.onChanged,
  });

  final Exercise exercise;
  final String characterKey;
  final bool locked;
  final AnswerChanged onChanged;
  final bool? correct;

  @override
  State<_SelectMeaning> createState() => _SelectMeaningState();
}

class _SelectMeaningState extends State<_SelectMeaning> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final p = widget.exercise.payload;
    final options = (p['options'] as List).cast<String>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Title(widget.exercise.prompt),
        CharacterSays(
          characterKey: widget.characterKey,
          pose: Pose.talk,
          size: 110,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p['tibetan'] as String, style: tibetanStyle(size: 30)),
              if (p['wylie'] != null)
                Text(
                  p['wylie'] as String,
                  style: const TextStyle(
                    color: AppColors.faint,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        for (final (i, o) in options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OptionTile(
              key: Key('option-$o'),
              selected: _selected == o,
              correct: widget.correct,
              onTap: widget.locked
                  ? null
                  : () {
                      setState(() => _selected = o);
                      widget.onChanged(o);
                    },
              child: Row(
                children: [
                  _IndexBadge(
                    i + 1,
                    selected: _selected == o,
                    correct: widget.correct,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      o,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: OptionTile.inkFor(
                          selected: _selected == o,
                          correct: widget.correct,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _IndexBadge extends StatelessWidget {
  const _IndexBadge(this.n, {required this.selected, this.correct});

  final int n;
  final bool selected;
  final bool? correct;

  @override
  Widget build(BuildContext context) {
    final ink = selected
        ? OptionTile.inkFor(selected: true, correct: correct)
        : AppColors.faint;
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: selected ? ink.withValues(alpha: 0.5) : AppColors.border,
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        '$n',
        style: TextStyle(color: ink, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _SelectTibetan extends StatefulWidget {
  const _SelectTibetan({
    this.correct,
    required this.exercise,
    required this.locked,
    required this.onChanged,
  });

  final Exercise exercise;
  final bool locked;
  final AnswerChanged onChanged;
  final bool? correct;

  @override
  State<_SelectTibetan> createState() => _SelectTibetanState();
}

class _SelectTibetanState extends State<_SelectTibetan> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final options = (widget.exercise.payload['options'] as List).cast<Map>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Title(widget.exercise.prompt),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.95,
          children: [
            for (final o in options)
              OptionTile(
                key: Key('option-${o['tibetan']}'),
                selected: _selected == o['tibetan'],
                correct: widget.correct,
                onTap: widget.locked
                    ? null
                    : () {
                        setState(() => _selected = o['tibetan'] as String);
                        widget.onChanged(_selected);
                      },
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        child: Text(
                          o['tibetan'] as String,
                          style: tibetanStyle(
                            size: 38,
                            color: OptionTile.inkFor(
                              selected: _selected == o['tibetan'],
                              correct: widget.correct,
                            ),
                          ),
                        ),
                      ),
                      if (o['wylie'] != null)
                        Text(
                          o['wylie'] as String,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// "Select the correct image": hear a new word, peek at its meaning, and pick
/// the matching picture.
///
/// Payload: `word` (vocab key), `tibetan`, `wylie`, `english` (hint shown on
/// tap), `new_word`, `audio` (word key), `options` [{word, label, image}],
/// `answer` (a label). See [Media] for how keys map to files.
class _SelectImage extends StatefulWidget {
  const _SelectImage({
    this.correct,
    required this.exercise,
    required this.locked,
    required this.onChanged,
  });

  final Exercise exercise;
  final bool locked;
  final AnswerChanged onChanged;
  final bool? correct;

  @override
  State<_SelectImage> createState() => _SelectImageState();
}

class _SelectImageState extends State<_SelectImage> with _PlaysAudio {
  String? _selected;
  final _hint = OverlayPortalController();
  final _hintLink = LayerLink();
  final _hintGroup = Object();

  @override
  void initState() {
    super.initState();
    final p = widget.exercise.payload;
    preloadAudio([
      if (p['audio'] != null) Media.wordAudio(p['audio'] as String),
      for (final o in (p['options'] as List).cast<Map>())
        if (o['word'] != null) Media.wordAudio(o['word'] as String),
    ]);
  }

  void _play() {
    final key = widget.exercise.payload['audio'] as String?;
    if (key == null) return;
    playAsset(
      Media.wordAudio(key),
      missingMessage: 'No recording for this word yet.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.exercise.payload;
    final options = (p['options'] as List).cast<Map>();
    final isNew = p['new_word'] == true;
    final wordColor = isNew ? AppColors.purple : AppColors.ink;
    // No page scroll: the pictures share whatever height is left below the
    // word (see _fitGrid).
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isNew && !_PreviousMistake.of(context))
            const _ExerciseBadge.newWord(),
          _Title(widget.exercise.prompt),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _SpeakerButton(key: const Key('play-audio'), onTap: _play),
              const SizedBox(width: 16),
              Flexible(
                child: TapRegion(
                  groupId: _hintGroup,
                  onTapOutside: (_) => _hint.hide(),
                  child: CompositedTransformTarget(
                    link: _hintLink,
                    child: OverlayPortal(
                      controller: _hint,
                      // Floats over the pictures instead of pushing them down.
                      overlayChildBuilder: (_) => Positioned(
                        left: 0,
                        top: 0,
                        child: CompositedTransformFollower(
                          link: _hintLink,
                          targetAnchor: Alignment.bottomLeft,
                          offset: const Offset(-6, 2),
                          child: TapRegion(
                            groupId: _hintGroup,
                            child: _HintBubble(
                              key: const Key('hint-translation'),
                              text: p['english'] as String,
                            ),
                          ),
                        ),
                      ),
                      child: GestureDetector(
                        key: const Key('hint-word'),
                        behavior: HitTestBehavior.opaque,
                        onTap: _hint.toggle,
                        child: _DottedUnderline(
                          color: isNew ? AppColors.purple : AppColors.faint,
                          child: Text(
                            p['tibetan'] as String,
                            style: tibetanStyle(
                              size: 32,
                              color: wordColor,
                            ).copyWith(height: 1.35),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Expanded(
            child: _fitGrid(
              children: [
                for (final o in options)
                  OptionTile(
                    key: Key('option-${o['label']}'),
                    selected: _selected == o['label'],
                    correct: widget.correct,
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                    onTap: widget.locked
                        ? null
                        : () {
                            // Say the picture's word (silent until it's recorded).
                            if (o['word'] != null) {
                              playAsset(Media.wordAudio(o['word'] as String));
                            }
                            setState(() => _selected = o['label'] as String);
                            widget.onChanged(_selected);
                          },
                    child: Column(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Image.asset(
                              Media.image(o['image'] as String),
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.image_outlined,
                                size: 64,
                                color: AppColors.faint,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          o['label'] as String,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: OptionTile.inkFor(
                              selected: _selected == o['label'],
                              correct: widget.correct,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Two columns of picture tiles sized to fit [Expanded] space: as tall as
  /// 0.8 of their width when there is room, shorter when there isn't. Only
  /// a very short screen (tiles under minTile) scrolls, inside the grid.
  static Widget _fitGrid({required List<Widget> children}) {
    const gap = 16.0, bottom = 16.0, minTile = 120.0;
    return LayoutBuilder(
      builder: (context, c) {
        final rows = (children.length / 2).ceil();
        final width = (c.maxWidth - gap) / 2;
        final fit = (c.maxHeight - bottom - gap * (rows - 1)) / rows;
        final height = min(width / 0.8, fit);
        final fits = height >= minTile;
        return GridView.count(
          crossAxisCount: 2,
          padding: const EdgeInsets.only(bottom: bottom),
          physics: fits ? const NeverScrollableScrollPhysics() : null,
          mainAxisSpacing: gap,
          crossAxisSpacing: gap,
          childAspectRatio: width / (fits ? height : minTile),
          children: children,
        );
      },
    );
  }
}

/// "Select the correct translation": a character says an English word; the
/// learner picks its Tibetan from full-width options (tapping one says it).
///
/// Payload: `english`, `options` [{tibetan, word}], `answer` (a tibetan text),
/// `speaker` (optional character key; defaults to the unit's host).
class _SelectTranslation extends StatefulWidget {
  const _SelectTranslation({
    this.correct,
    required this.exercise,
    required this.characterKey,
    required this.locked,
    required this.onChanged,
  });

  final Exercise exercise;
  final String characterKey;
  final bool locked;
  final AnswerChanged onChanged;
  final bool? correct;

  @override
  State<_SelectTranslation> createState() => _SelectTranslationState();
}

class _SelectTranslationState extends State<_SelectTranslation>
    with _PlaysAudio {
  String? _selected;

  List<Map> get _options =>
      (widget.exercise.payload['options'] as List).cast<Map>();

  @override
  void initState() {
    super.initState();
    preloadAudio([
      for (final o in _options)
        if (o['word'] != null) Media.wordAudio(o['word'] as String),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.exercise.payload;
    final speaker = p['speaker'] as String? ?? widget.characterKey;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Title(widget.exercise.prompt),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CharacterImage(
              characterKey: speaker,
              pose: Pose.talk,
              size: _Room.fit(context, 96, 150),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(top: 40),
                child: SpeechBubble(
                  child: Text(
                    p['english'] as String,
                    key: const Key('prompt-english'),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: _Room.fit(context, 16, 40)),
        for (final o in _options)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: OptionTile(
              key: Key('option-${o['tibetan']}'),
              selected: _selected == o['tibetan'],
              correct: widget.correct,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              onTap: widget.locked
                  ? null
                  : () {
                      if (o['word'] != null) {
                        playAsset(Media.wordAudio(o['word'] as String));
                      }
                      setState(() => _selected = o['tibetan'] as String);
                      widget.onChanged(_selected);
                    },
              child: Center(
                child: Text(
                  o['tibetan'] as String,
                  style: tibetanStyle(
                    size: 26,
                    color: OptionTile.inkFor(
                      selected: _selected == o['tibetan'],
                      correct: widget.correct,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// "Fill in the blank": a character says a Tibetan sentence with one word
/// left as a gap; the learner picks the missing word from full-width options
/// (tapping one says it and puts it in the gap). After Check the word in the
/// gap turns green or red with the picked option.
///
/// Payload: `before`, `after` (sentence text around the gap), `options`
/// [{tibetan, word}], `answer` (a tibetan text), `sentence` (the whole
/// sentence, shown as the correct answer), `speaker` (optional character key;
/// defaults to the unit's host).
class _FillBlank extends StatefulWidget {
  const _FillBlank({
    this.correct,
    required this.exercise,
    required this.characterKey,
    required this.locked,
    required this.onChanged,
  });

  final Exercise exercise;
  final String characterKey;
  final bool locked;
  final AnswerChanged onChanged;
  final bool? correct;

  @override
  State<_FillBlank> createState() => _FillBlankState();
}

class _FillBlankState extends State<_FillBlank> with _PlaysAudio {
  String? _selected;

  List<Map> get _options =>
      (widget.exercise.payload['options'] as List).cast<Map>();

  @override
  void initState() {
    super.initState();
    preloadAudio([
      for (final o in _options)
        if (o['word'] != null) Media.wordAudio(o['word'] as String),
    ]);
  }

  /// The gap: an empty underline, or the picked word in its option's colour.
  InlineSpan _gap() {
    final picked = _selected;
    if (picked == null) {
      return const WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: SizedBox(
          key: Key('blank-gap'),
          width: 64,
          height: 30,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.border, width: 2),
              ),
            ),
          ),
        ),
      );
    }
    return TextSpan(
      text: picked,
      style: TextStyle(
        color: OptionTile.inkFor(selected: true, correct: widget.correct),
        decoration: TextDecoration.underline,
        decorationColor: OptionTile.inkFor(
          selected: true,
          correct: widget.correct,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.exercise.payload;
    final speaker = p['speaker'] as String? ?? widget.characterKey;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Title(widget.exercise.prompt),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CharacterImage(
              characterKey: speaker,
              pose: Pose.talk,
              size: _Room.fit(context, 96, 150),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(top: 40),
                child: SpeechBubble(
                  child: Text.rich(
                    key: const Key('blank-sentence'),
                    TextSpan(
                      style: tibetanStyle(size: 24),
                      children: [
                        TextSpan(text: p['before'] as String? ?? ''),
                        _gap(),
                        TextSpan(text: p['after'] as String? ?? ''),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: _Room.fit(context, 16, 40)),
        for (final o in _options)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: OptionTile(
              key: Key('option-${o['tibetan']}'),
              selected: _selected == o['tibetan'],
              correct: widget.correct,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              onTap: widget.locked
                  ? null
                  : () {
                      if (o['word'] != null) {
                        playAsset(Media.wordAudio(o['word'] as String));
                      }
                      setState(() => _selected = o['tibetan'] as String);
                      widget.onChanged(_selected);
                    },
              child: Center(
                child: Text(
                  o['tibetan'] as String,
                  style: tibetanStyle(
                    size: 26,
                    color: OptionTile.inkFor(
                      selected: _selected == o['tibetan'],
                      correct: widget.correct,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// "Tap the matching pairs": English words on the left, their Tibetan on the
/// right, each column in its own order. Tap one of each: a right pair flashes
/// green and fades out, a wrong one flashes red. Tapping a Tibetan word says
/// it. When every pair is matched the page calls `onSolved` (no Check).
///
/// Payload: `english` [{text, word}], `tibetan` [{text, word}] (pairs share a
/// `word` key), `answer` (word keys).
///
/// `listen_match` is the listening version: the Tibetan words are audio tiles
/// (speaker and sound wave, no text) in the left column and the English is in
/// the right one.
///
/// `letter_match` pairs Tibetan letters (left) with their Wylie (right, in
/// `english`). Each letter names its own recording in `audio`.
class _Match extends StatefulWidget {
  const _Match({required this.exercise, required this.locked, this.onSolved});

  final Exercise exercise;
  final bool locked;
  final void Function(bool firstTry)? onSolved;

  @override
  State<_Match> createState() => _MatchState();
}

class _MatchState extends State<_Match> with _PlaysAudio {
  static const flash = Duration(milliseconds: 400);

  int? _en; // selected index in the English column
  int? _bo; // selected index in the Tibetan column
  bool? _pairRight; // set while a picked pair flashes green/red
  final Set<String> _matched = {}; // word keys
  int _mistakes = 0;

  List<Map> _column(String side) =>
      (widget.exercise.payload[side] as List).cast<Map>();

  /// Tibetan words are heard, not read, and sit on the left.
  bool get _listen => widget.exercise.type == 'listen_match';

  /// Plain `match` has English on the left; the others have Tibetan there.
  bool get _tibetanFirst => widget.exercise.type != 'match';

  /// A Tibetan tile's recording: its own `audio`, or else its word's.
  String? _audioOf(Map item) {
    if (item['audio'] case final String path) return Media.audio(path);
    if (item['word'] case final String key) return Media.wordAudio(key);
    return null;
  }

  /// Dings and buzzes play on their own players: playing a clip stops the
  /// others in its set, and a word must not be cut off by the ding.
  final _sfx = AudioClips();

  @override
  void initState() {
    super.initState();
    _sfx.preload([Media.sfx('correct'), Media.sfx('wrong')]);
    preloadAudio([for (final t in _column('tibetan')) ?_audioOf(t)]);
  }

  @override
  void dispose() {
    _sfx.dispose();
    super.dispose();
  }

  void _tap({required bool english, required int i}) {
    if (widget.locked || _pairRight != null) return;
    if (!english) {
      final path = _audioOf(_column('tibetan')[i]);
      if (path != null) playAsset(path);
    }
    setState(() {
      if (english) {
        _en = _en == i ? null : i;
      } else {
        _bo = _bo == i ? null : i;
      }
    });
    if (_en != null && _bo != null) _judge();
  }

  void _judge() {
    final en = _column('english')[_en!]['word'] as String;
    final bo = _column('tibetan')[_bo!]['word'] as String;
    final right = en == bo;
    if (!right) _mistakes++;
    _sfx.play(Media.sfx(right ? 'correct' : 'wrong'));
    setState(() => _pairRight = right);
    Future.delayed(flash, () {
      if (!mounted) return;
      setState(() {
        if (right) _matched.add(en);
        _en = _bo = _pairRight = null;
      });
      if (_matched.length == _column('english').length) {
        widget.onSolved?.call(_mistakes == 0);
      }
    });
  }

  Widget _tile({required bool english, required int i, required Map item}) {
    final done = _matched.contains(item['word']);
    final selected = english ? _en == i : _bo == i;
    final text = item['text'] as String;
    final ink = done
        ? AppColors.faint
        : OptionTile.inkFor(selected: selected, correct: _pairRight);
    return OptionTile(
      key: Key('match-${english ? 'en' : 'bo'}-$i'),
      selected: selected,
      correct: _pairRight,
      disabled: done,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      onTap: () => _tap(english: english, i: i),
      child: SizedBox(
        height: 56,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: !english && _listen
                ? _AudioLabel(
                    seed: i,
                    color: done || selected ? ink : AppColors.blue,
                  )
                : Text(
                    text,
                    style: english
                        ? TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          )
                        : tibetanStyle(size: 26, color: ink),
                  ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final english = _column('english');
    final tibetan = _column('tibetan');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Title(widget.exercise.prompt),
        SizedBox(height: _Room.fit(context, 0, 60)),
        for (var i = 0; i < english.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Expanded(
                  child: _tibetanFirst
                      ? _tile(english: false, i: i, item: tibetan[i])
                      : _tile(english: true, i: i, item: english[i]),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: _tibetanFirst
                      ? _tile(english: true, i: i, item: english[i])
                      : _tile(english: false, i: i, item: tibetan[i]),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// "What do you hear?": a big speaker plays one letter; the learner picks its
/// Wylie from a grid of boxes (tapping one plays that box's letter).
///
/// Payload: `audio` (recording under assets/audio/), `options`
/// [{label, audio}], `answer` (a label).
class _ListenSelect extends StatefulWidget {
  const _ListenSelect({
    this.correct,
    required this.exercise,
    required this.locked,
    required this.onChanged,
  });

  final Exercise exercise;
  final bool locked;
  final AnswerChanged onChanged;
  final bool? correct;

  @override
  State<_ListenSelect> createState() => _ListenSelectState();
}

class _ListenSelectState extends State<_ListenSelect> with _PlaysAudio {
  String? _selected;

  String get _audio => Media.audio(widget.exercise.payload['audio'] as String);
  List<Map> get _options =>
      (widget.exercise.payload['options'] as List).cast<Map>();

  @override
  void initState() {
    super.initState();
    preloadAudio([
      _audio,
      for (final o in _options) Media.audio(o['audio'] as String),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final speaker = _Room.fit(context, 96, 150);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Title(widget.exercise.prompt),
        SizedBox(height: _Room.fit(context, 0, 28)),
        Center(
          child: Pressable3D(
            key: const Key('play-audio'),
            color: AppColors.blue,
            lipColor: AppColors.blueDark,
            borderRadius: BorderRadius.circular(speaker / 5),
            lip: 5,
            onTap: () => playAsset(
              _audio,
              missingMessage: 'No recording for this sound yet.',
            ),
            child: SizedBox.square(
              dimension: speaker,
              child: Icon(
                Icons.volume_up_rounded,
                color: Colors.white,
                size: speaker * 0.6,
              ),
            ),
          ),
        ),
        SizedBox(height: _Room.fit(context, 16, 44)),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: _Room.fit(context, 1.9, 1.5),
          children: [
            for (final o in _options)
              OptionTile(
                key: Key('option-${o['label']}'),
                selected: _selected == o['label'],
                correct: widget.correct,
                onTap: widget.locked
                    ? null
                    : () {
                        playAsset(Media.audio(o['audio'] as String));
                        setState(() => _selected = o['label'] as String);
                        widget.onChanged(_selected);
                      },
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      o['label'] as String,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: OptionTile.inkFor(
                          selected: _selected == o['label'],
                          correct: widget.correct,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// An audio tile's face: a speaker and a sound wave. [seed] varies the wave so
/// neighbouring tiles don't look identical.
class _AudioLabel extends StatelessWidget {
  const _AudioLabel({required this.seed, required this.color});

  final int seed;
  final Color color;

  static const _wave = [4, 10, 6, 16, 24, 12, 28, 18, 26, 14, 22, 8, 12, 6];

  @override
  Widget build(BuildContext context) => Row(
    key: const Key('audio-label'),
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.volume_up_rounded, color: color, size: 30),
      const SizedBox(width: 12),
      for (var b = 0; b < 12; b++)
        Container(
          width: 3,
          height: _wave[(b + seed * 3) % _wave.length].toDouble(),
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
    ],
  );
}

/// Tag above an exercise: purple "NEW WORD" or red "HARD EXERCISE".
class _ExerciseBadge extends StatelessWidget {
  const _ExerciseBadge.newWord()
    : this._(
        const Key('new-word-badge'),
        'NEW WORD',
        AppColors.purple,
        Icons.auto_awesome_rounded,
      );

  /// [index] of [total] hard pages in the session, shown as "(1/3)".
  const _ExerciseBadge.hard({int? index, int? total})
    : this._(
        const Key('hard-badge'),
        index != null && total != null
            ? 'HARD EXERCISE ($index/$total)'
            : 'HARD EXERCISE',
        AppColors.red,
        Icons.fitness_center_rounded,
      );

  const _ExerciseBadge._(this.rowKey, this.label, this.color, this.icon);

  final Key rowKey;
  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: _Room.fit(context, 4, 10)),
    child: Row(
      key: rowKey,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 10),
        // Wraps rather than overflowing on narrow phones.
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SpeakerButton extends StatelessWidget {
  const _SpeakerButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable3D(
    color: AppColors.blue,
    lipColor: AppColors.blueDark,
    borderRadius: BorderRadius.circular(16),
    lip: 4,
    onTap: onTap,
    child: const SizedBox(
      width: 56,
      height: 56,
      child: Icon(Icons.volume_up_rounded, color: Colors.white, size: 32),
    ),
  );
}

/// Duolingo-style dotted underline marking a word that can be tapped for a hint.
class _DottedUnderline extends StatelessWidget {
  const _DottedUnderline({
    required this.child,
    required this.color,
    this.bold = false,
  });

  final Widget child;
  final Color color;

  /// Heavier dots, marking a word that's new on this page.
  final bool bold;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _DotsPainter(color, bold ? 3.5 : 2.5),
    child: Padding(padding: const EdgeInsets.only(bottom: 6), child: child),
  );
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter(this.color, this.thickness);

  final Color color;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;
    final y = size.height - 2;
    for (double x = 2; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, y), Offset(x + 2, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.thickness != thickness;
}

/// Duolingo-style hint popover: white card with an arrow pointing up at the word.
class _HintBubble extends StatelessWidget {
  const _HintBubble({super.key, required this.text});

  final String text;

  static const _side = BorderSide(color: AppColors.border, width: 2);

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Container(
        margin: const EdgeInsets.only(top: 8),
        constraints: const BoxConstraints(minWidth: 80, maxWidth: 260),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.fromBorderSide(_side),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      // Arrow: a rotated square whose white fill hides the card's top border.
      Positioned(
        top: 2,
        left: 26,
        child: Transform.rotate(
          angle: pi / 4,
          child: Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: _side, left: _side),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Translate extends StatefulWidget {
  const _Translate({
    required this.exercise,
    required this.characterKey,
    required this.locked,
    required this.onChanged,
  });

  final Exercise exercise;
  final String characterKey;
  final bool locked;
  final AnswerChanged onChanged;

  @override
  State<_Translate> createState() => _TranslateState();
}

class _TranslateState extends State<_Translate> {
  final List<int> _picked = []; // indices into tokens

  List<String> get _tokens =>
      (widget.exercise.payload['tokens'] as List).cast<String>();
  bool get _toTibetan => widget.exercise.payload['direction'] == 'en_bo';

  void _emit() => widget.onChanged(
    _picked.isEmpty ? null : _picked.map((i) => _tokens[i]).join('|'),
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.exercise.payload;
    final source = p['source'] as String;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Title(widget.exercise.prompt),
        CharacterSays(
          characterKey: widget.characterKey,
          pose: Pose.talk,
          size: 110,
          child: Text(
            source,
            style: _toTibetan
                ? const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)
                : tibetanStyle(size: 24),
          ),
        ),
        const SizedBox(height: 12),
        _AnswerLines(
          rows: 3,
          children: [
            for (final i in _picked)
              _TokenChip(
                key: Key('answer-$i'),
                text: _tokens[i],
                tibetan: _toTibetan,
                onTap: widget.locked
                    ? null
                    : () {
                        setState(() => _picked.remove(i));
                        _emit();
                      },
              ),
          ],
        ),
        const SizedBox(height: 28),
        // Word bank
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 10,
          children: [
            for (final (i, t) in _tokens.indexed)
              _picked.contains(i)
                  ? _TokenChip(text: t, tibetan: _toTibetan, ghost: true)
                  : _TokenChip(
                      key: Key('token-$i'),
                      text: t,
                      tibetan: _toTibetan,
                      onTap: widget.locked
                          ? null
                          : () {
                              setState(() => _picked.add(i));
                              _emit();
                            },
                    ),
          ],
        ),
      ],
    );
  }
}

/// Gives an exercise its own preloaded [AudioClips], released on dispose.
mixin _PlaysAudio<T extends StatefulWidget> on State<T> {
  final _clips = AudioClips();

  void preloadAudio(Iterable<String> paths) => _clips.preload(paths);

  @override
  void dispose() {
    _clips.dispose();
    super.dispose();
  }

  /// Plays [path] (see [Media]). Shows [missingMessage] in a snackbar if the
  /// clip can't be played; stays silent when it's null.
  Future<void> playAsset(
    String path, {
    double rate = 1,
    String? missingMessage,
  }) async {
    final ok = await _clips.play(path, rate: rate);
    if (ok || missingMessage == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(missingMessage)));
  }
}

/// "Tap what you hear": a character speaks a sentence; the learner taps word
/// tiles into the answer lines in order. Tapping a placed tile sends it back.
///
/// The sentence plays only when the learner taps the bubble (or SLOW).
///
/// Payload: `speaker` (optional character key; defaults to the unit's host),
/// `audio` (sentence key), `english`, `tokens` [{text, word}], `answer`
/// (token texts in order). Optional: `new_word` (NEW WORD tag),
/// `tap_hint_token` (a tile spotlighted with "Tap on a word to see its
/// meaning!" when the page opens; tapping it there plays the word and shows
/// `tap_hint_meaning` under it without placing the tile).
class _ListenTap extends StatefulWidget {
  const _ListenTap({
    required this.exercise,
    required this.characterKey,
    required this.locked,
    required this.onChanged,
  });

  final Exercise exercise;
  final String characterKey;
  final bool locked;
  final AnswerChanged onChanged;

  @override
  State<_ListenTap> createState() => _ListenTapState();
}

class _ListenTapState extends State<_ListenTap> with _PlaysAudio {
  final List<int> _picked = []; // indices into tokens, in answer order

  /// "Tap on a word" spotlight on one tile, shown once when the page opens,
  /// then that tile's meaning under it.
  final _tapHint = OverlayPortalController();
  final _meaning = OverlayPortalController();
  final _tapHintKey = GlobalKey();
  final _tapHintLink = LayerLink();
  bool _tapHintChecked = false;

  List<Map> get _tokens => (widget.exercise.payload['tokens'] as List).cast();
  int? get _tapHintToken => widget.exercise.payload['tap_hint_token'] as int?;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tapHintChecked) return;
    _tapHintChecked = true;
    // A re-asked page has already taught this.
    if (_tapHintToken == null || _PreviousMistake.of(context)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tapHint.show();
    });
  }

  Widget _tapHintOverlay(BuildContext context) => _TapHintSpotlight(
    target: _tapHintKey,
    link: _tapHintLink,
    onDismiss: _tapHint.hide,
    onTapTarget: () {
      _tapHint.hide();
      _playWord(_tapHintToken!);
      _meaning.show();
    },
  );

  Widget _meaningOverlay(BuildContext context) => Positioned(
    left: 0,
    top: 0,
    child: CompositedTransformFollower(
      link: _tapHintLink,
      targetAnchor: Alignment.bottomCenter,
      followerAnchor: Alignment.topCenter,
      offset: const Offset(0, 4),
      child: TapRegion(
        onTapOutside: (_) => _meaning.hide(),
        child: _HintList(
          key: const Key('hint-list'),
          items: [widget.exercise.payload['tap_hint_meaning'] as String? ?? ''],
        ),
      ),
    ),
  );

  /// Tile [i]'s chip; the spotlighted tile is also the hints' anchor.
  Widget _tile(int i, Widget chip) => i == _tapHintToken
      ? CompositedTransformTarget(
          key: _tapHintKey,
          link: _tapHintLink,
          child: chip,
        )
      : chip;

  @override
  void initState() {
    super.initState();
    preloadAudio([
      Media.sentenceAudio(widget.exercise.payload['audio'] as String),
      for (final t in _tokens)
        if (t['word'] != null) Media.wordAudio(t['word'] as String),
    ]);
  }

  void _playSentence({double rate = 1}) => playAsset(
    Media.sentenceAudio(widget.exercise.payload['audio'] as String),
    rate: rate,
    missingMessage: 'No recording for this sentence yet.',
  );

  void _playWord(int i) {
    final key = _tokens[i]['word'] as String?;
    if (key != null) playAsset(Media.wordAudio(key));
  }

  void _emit() => widget.onChanged(
    _picked.isEmpty
        ? null
        : _picked.map((i) => _tokens[i]['text'] as String).join('|'),
  );

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _tapHint,
    overlayChildBuilder: _tapHintOverlay,
    child: OverlayPortal(
      controller: _meaning,
      overlayChildBuilder: _meaningOverlay,
      child: _page(),
    ),
  );

  Widget _page() {
    final speaker =
        widget.exercise.payload['speaker'] as String? ?? widget.characterKey;
    final firstTime = !_PreviousMistake.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.exercise.payload['new_word'] == true && firstTime)
          const _ExerciseBadge.newWord(),
        _Title(widget.exercise.prompt),
        SizedBox(height: _Room.fit(context, 0, 12)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            CharacterImage(
              characterKey: speaker,
              pose: Pose.talk,
              size: _Room.fit(context, 90, 170),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: _Room.fit(context, 0, 20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    GestureDetector(
                      key: const Key('play-sentence'),
                      behavior: HitTestBehavior.opaque,
                      onTap: _playSentence,
                      child: const SpeechBubble(
                        child: Row(
                          children: [
                            Icon(
                              Icons.volume_up_rounded,
                              color: AppColors.blue,
                              size: 30,
                            ),
                            SizedBox(width: 10),
                            Expanded(child: _Waveform()),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: _Room.fit(context, 0, 6)),
                    TextButton(
                      key: const Key('play-slow'),
                      style: TextButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        minimumSize: Size(64, _Room.fit(context, 36, 48)),
                      ),
                      onPressed: () => _playSentence(rate: 0.6),
                      child: const Text(
                        'SLOW',
                        style: TextStyle(
                          color: AppColors.blue,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        _AnswerLines(
          children: [
            for (final i in _picked)
              _TokenChip(
                key: Key('answer-$i'),
                text: _tokens[i]['text'] as String,
                tibetan: true,
                onTap: widget.locked
                    ? null
                    : () {
                        setState(() => _picked.remove(i));
                        _emit();
                      },
              ),
          ],
        ),
        SizedBox(height: _Room.fit(context, 8, 48)),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 10,
          children: [
            for (final (i, t) in _tokens.indexed)
              _tile(
                i,
                _picked.contains(i)
                    ? _TokenChip(
                        text: t['text'] as String,
                        tibetan: true,
                        ghost: true,
                      )
                    : _TokenChip(
                        key: Key('token-$i'),
                        text: t['text'] as String,
                        tibetan: true,
                        onTap: widget.locked
                            ? null
                            : () {
                                _meaning.hide();
                                _playWord(i);
                                setState(() => _picked.add(i));
                                _emit();
                              },
                      ),
              ),
          ],
        ),
      ],
    );
  }
}

/// "Translate this sentence": a character speaks a Tibetan sentence in a
/// bubble; tapping a word in it plays that word and shows its possible
/// meanings. The learner builds the English translation from word tiles.
///
/// Payload: `audio` (sentence key), `words` [{text, word, hints}], `tokens`
/// (English tiles), `answer` (tile texts in order).
///
/// `translate_to_bo` is the reverse: the bubble shows English (`words` have
/// Tibetan hints, no `word` or `audio`) and `tokens` are Tibetan [{text, word}].
/// Optional: `hard` (HARD EXERCISE tag), `speaker` (character key), `pose`.
class _TranslateTap extends StatefulWidget {
  const _TranslateTap({
    required this.exercise,
    required this.characterKey,
    required this.locked,
    required this.onChanged,
  });

  final Exercise exercise;
  final String characterKey;
  final bool locked;
  final AnswerChanged onChanged;

  @override
  State<_TranslateTap> createState() => _TranslateTapState();
}

class _TranslateTapState extends State<_TranslateTap> with _PlaysAudio {
  final List<int> _picked = []; // indices into tokens, in answer order
  final _hint = OverlayPortalController();
  final _hintGroup = Object();
  late final List<LayerLink> _links = [for (final _ in _words) LayerLink()];
  int _open = 0; // which word's hints the popover shows

  /// "Tap on a word" spotlight, shown once when the page opens.
  final _tapHint = OverlayPortalController();
  final _tapHintWordKey = GlobalKey();
  bool _tapHintChecked = false;

  List<Map> get _words => (widget.exercise.payload['words'] as List).cast();
  List<String> get _tokens => [
    for (final t in widget.exercise.payload['tokens'] as List)
      t is Map ? t['text'] as String : t as String,
  ];
  int? get _tapHintWord => widget.exercise.payload['tap_hint_word'] as int?;
  bool get _toTibetan => widget.exercise.type == 'translate_to_bo';
  String? get _audio => widget.exercise.payload['audio'] as String?;

  /// Word key of tile [i]; English tiles have none.
  String? _tokenWord(int i) {
    final t = (widget.exercise.payload['tokens'] as List)[i];
    return t is Map ? t['word'] as String? : null;
  }

  void _playTile(int i) {
    final key = _tokenWord(i);
    if (key != null) playAsset(Media.wordAudio(key));
  }

  @override
  void initState() {
    super.initState();
    preloadAudio([
      if (_audio != null) Media.sentenceAudio(_audio!),
      for (final w in _words)
        if (w['word'] != null) Media.wordAudio(w['word'] as String),
      for (var i = 0; i < _tokens.length; i++)
        if (_tokenWord(i) != null) Media.wordAudio(_tokenWord(i)!),
    ]);
  }

  void _playSentence() => playAsset(
    Media.sentenceAudio(_audio!),
    missingMessage: 'No recording for this sentence yet.',
  );

  void _tapWord(int i) {
    final key = _words[i]['word'] as String?;
    if (key != null) playAsset(Media.wordAudio(key));
    if (_hint.isShowing && _open == i) {
      _hint.hide();
    } else {
      setState(() => _open = i);
      _hint.show();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tapHintChecked) return;
    _tapHintChecked = true;
    // A re-asked page has already taught this.
    if (_tapHintWord == null || _PreviousMistake.of(context)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tapHint.show();
    });
  }

  Widget _tapHintOverlay(BuildContext context) => _TapHintSpotlight(
    target: _tapHintWordKey,
    link: _links[_tapHintWord!],
    onDismiss: _tapHint.hide,
    onTapTarget: () {
      _tapHint.hide();
      _tapWord(_tapHintWord!);
    },
  );

  void _emit() => widget.onChanged(
    _picked.isEmpty ? null : _picked.map((i) => _tokens[i]).join('|'),
  );

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _tapHint,
    overlayChildBuilder: _tapHintOverlay,
    child: _page(),
  );

  Widget _page() {
    final p = widget.exercise.payload;
    final firstTime = !_PreviousMistake.of(context);
    final edge = _Room.fit(context, 2, 16);
    return ListView(
      padding: EdgeInsets.fromLTRB(16, edge, 16, edge),
      children: [
        if (p['new_word'] == true && firstTime) const _ExerciseBadge.newWord(),
        if (p['hard'] == true && firstTime)
          _ExerciseBadge.hard(
            index: p['hard_index'] as int?,
            total: p['hard_total'] as int?,
          ),
        _Title(widget.exercise.prompt),
        Row(
          crossAxisAlignment: _toTibetan
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.end,
          children: [
            CharacterImage(
              characterKey: p['speaker'] as String? ?? widget.characterKey,
              pose: Pose.values.asNameMap()[p['pose']] ?? Pose.talk,
              size: _Room.fit(context, 64, 150),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: _toTibetan ? 0 : _Room.fit(context, 4, 20),
                ),
                child: TapRegion(
                  groupId: _hintGroup,
                  onTapOutside: (_) => _hint.hide(),
                  child: OverlayPortal(
                    controller: _hint,
                    overlayChildBuilder: (_) => Positioned(
                      left: 0,
                      top: 0,
                      child: CompositedTransformFollower(
                        link: _links[_open],
                        targetAnchor: Alignment.bottomCenter,
                        followerAnchor: Alignment.topCenter,
                        offset: const Offset(0, 4),
                        child: TapRegion(
                          groupId: _hintGroup,
                          child: _HintList(
                            key: const Key('hint-list'),
                            tibetan: _toTibetan,
                            items: (_words[_open]['hints'] as List)
                                .cast<String>(),
                          ),
                        ),
                      ),
                    ),
                    child: DialogueBubble(
                      child: Row(
                        children: [
                          if (_audio != null) ...[
                            GestureDetector(
                              key: const Key('play-sentence'),
                              behavior: HitTestBehavior.opaque,
                              onTap: _playSentence,
                              child: const Icon(
                                Icons.volume_up_rounded,
                                color: AppColors.blue,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              children: [
                                for (final (i, w) in _words.indexed)
                                  CompositedTransformTarget(
                                    key: i == _tapHintWord
                                        ? _tapHintWordKey
                                        : null,
                                    link: _links[i],
                                    child: GestureDetector(
                                      key: Key('hint-word-$i'),
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => _tapWord(i),
                                      child: _DottedUnderline(
                                        color: i == _tapHintWord
                                            ? AppColors.ink
                                            : AppColors.faint,
                                        bold: i == _tapHintWord,
                                        child: Text(
                                          w['text'] as String,
                                          style: _toTibetan
                                              ? const TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.ink,
                                                )
                                              : tibetanStyle(
                                                  size: 28,
                                                ).copyWith(height: 1.35),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        _AnswerLines(
          rows: 3,
          children: [
            for (final i in _picked)
              _TokenChip(
                key: Key('answer-$i'),
                text: _tokens[i],
                tibetan: _toTibetan,
                onTap: widget.locked
                    ? null
                    : () {
                        setState(() => _picked.remove(i));
                        _emit();
                      },
              ),
          ],
        ),
        SizedBox(height: _Room.fit(context, 4, 48)),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 10,
          children: [
            for (final (i, t) in _tokens.indexed)
              _picked.contains(i)
                  ? _TokenChip(text: t, tibetan: _toTibetan, ghost: true)
                  : _TokenChip(
                      key: Key('token-$i'),
                      text: t,
                      tibetan: _toTibetan,
                      onTap: widget.locked
                          ? null
                          : () {
                              _playTile(i);
                              setState(() => _picked.add(i));
                              _emit();
                            },
                    ),
          ],
        ),
      ],
    );
  }
}

/// The "Tap on a word to see its meaning!" overlay: dims the screen except a
/// circle around [target] (a widget inside a CompositedTransformTarget with
/// [link]) and shows the tip below it. Tapping the circle calls [onTapTarget];
/// tapping anywhere else calls [onDismiss].
class _TapHintSpotlight extends StatelessWidget {
  const _TapHintSpotlight({
    required this.target,
    required this.link,
    required this.onDismiss,
    required this.onTapTarget,
  });

  final GlobalKey target;
  final LayerLink link;
  final VoidCallback onDismiss;
  final VoidCallback onTapTarget;

  @override
  Widget build(BuildContext context) {
    final box = target.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return const SizedBox.shrink();
    final radius = box.size.longestSide / 2 + 8;

    // Keep the tip on screen; its arrow still points at the word.
    const margin = 12.0;
    final screen = MediaQuery.sizeOf(context).width;
    final width = min(230.0, screen - 2 * margin);
    final wordX = box.localToGlobal(box.size.center(Offset.zero)).dx;
    final shift =
        wordX.clamp(margin + width / 2, screen - margin - width / 2) - wordX;

    return Positioned.fill(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              key: const Key('tap-hint-scrim'),
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: IgnorePointer(
              child: CompositedTransformFollower(
                link: link,
                targetAnchor: Alignment.center,
                followerAnchor: Alignment.center,
                child: CustomPaint(
                  size: Size.zero,
                  painter: _SpotlightPainter(radius),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: CompositedTransformFollower(
              link: link,
              targetAnchor: Alignment.center,
              followerAnchor: Alignment.center,
              child: GestureDetector(
                key: const Key('tap-hint-word'),
                behavior: HitTestBehavior.opaque,
                onTap: onTapTarget,
                child: SizedBox.square(dimension: radius * 2),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: CompositedTransformFollower(
              link: link,
              targetAnchor: Alignment.center,
              followerAnchor: Alignment.topCenter,
              offset: Offset(shift, radius + 6),
              child: IgnorePointer(
                child: _TapHintTip(width: width, arrowShift: -shift),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dims everything except a circle around its (zero-size) position.
class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromCenter(center: center, width: 8000, height: 8000))
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.drawPath(path, Paint()..color = const Color(0x99000000));
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) => old.radius != radius;
}

/// White "Tap on a word to see its meaning!" tip with an upward arrow.
class _TapHintTip extends StatelessWidget {
  const _TapHintTip({required this.width, required this.arrowShift});

  final double width;
  final double arrowShift; // arrow's offset from the tip's center

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.translate(
          offset: Offset(arrowShift, 0),
          child: const CustomPaint(
            size: Size(22, 11),
            painter: _TipArrowPainter(),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Tap on a word',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                TextSpan(text: ' to see its meaning!'),
              ],
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ],
    ),
  );
}

class _TipArrowPainter extends CustomPainter {
  const _TipArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_TipArrowPainter old) => false;
}

/// Popover listing a word's possible meanings, one per row.
class _HintList extends StatelessWidget {
  const _HintList({super.key, required this.items, this.tibetan = false});

  final List<String> items;
  final bool tibetan;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 100),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border, width: 2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1F000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, t) in items.indexed) ...[
            if (i > 0)
              const Divider(height: 2, thickness: 2, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Text(
                t,
                textAlign: TextAlign.center,
                style: tibetan
                    ? tibetanStyle(size: 22, color: AppColors.ink)
                    : const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Static sound-wave bars shown in the speech bubble.
class _Waveform extends StatelessWidget {
  const _Waveform();

  static const _heights = <double>[
    4.0, 6, 10, 14, 8, 18, 24, 14, 28, 20, 12, 26, //
    30, 18, 10, 22, 16, 26, 12, 8, 14, 6, 4,
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 32,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          for (final h in _heights)
            Container(
              width: 3,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: AppColors.blue,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Ruled answer area (like lined paper) that tiles snap onto, row by row.
class _AnswerLines extends StatelessWidget {
  const _AnswerLines({required this.children, this.rows = 2});

  final List<Widget> children;
  final int rows; // ruled rows shown even when empty

  static const _slot = 60.0; // tile height

  @override
  Widget build(BuildContext context) {
    // Space between rows, a line running through it; tighter on small screens.
    final gap = _Room.fit(context, 6, 12);
    final row = _slot + gap;
    return CustomPaint(
      key: const Key('answer-lines'),
      painter: _RuledLinesPainter(row),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: rows * row),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: gap / 2),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: gap,
              children: [
                for (final c in children)
                  SizedBox(
                    height: _slot,
                    child: Center(widthFactor: 1, child: c),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RuledLinesPainter extends CustomPainter {
  const _RuledLinesPainter(this.row);

  final double row;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 2;
    for (double y = 1; y <= size.height; y += row) {
      final yy = y.clamp(1.0, size.height - 1);
      canvas.drawLine(Offset(0, yy), Offset(size.width, yy), paint);
    }
  }

  @override
  bool shouldRepaint(_RuledLinesPainter old) => old.row != row;
}

class _TokenChip extends StatelessWidget {
  const _TokenChip({
    super.key,
    required this.text,
    required this.tibetan,
    this.onTap,
    this.ghost = false,
  });

  final String text;
  final bool tibetan;
  final VoidCallback? onTap;
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: tibetan
          ? tibetanStyle(
              size: 20,
              color: ghost ? Colors.transparent : AppColors.ink,
            )
          : TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: ghost ? Colors.transparent : AppColors.ink,
            ),
    );
    final padding = tibetan
        ? const EdgeInsets.fromLTRB(14, 10, 14, 2)
        : const EdgeInsets.symmetric(horizontal: 14, vertical: 10);
    if (ghost) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(12),
        ),
        child: label,
      );
    }
    return Pressable3D(
      color: Colors.white,
      lipColor: AppColors.border,
      border: Border.all(color: AppColors.border, width: 2),
      borderRadius: BorderRadius.circular(12),
      lip: 3,
      onTap: onTap,
      child: Padding(padding: padding, child: label),
    );
  }
}
