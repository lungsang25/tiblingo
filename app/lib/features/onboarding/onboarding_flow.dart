import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/characters.dart';
import '../../core/theme.dart';
import '../../widgets/character_image.dart';
import '../../widgets/duo_button.dart';
import '../../widgets/option_tile.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/speech_bubble.dart';
import 'onboarding_state.dart';

class _Choice<T> {
  const _Choice(
    this.value,
    this.label, {
    this.leading,
    this.trailing,
    this.subtitle,
    this.disabled = false,
  });

  final T value;
  final String label;
  final Widget? leading;
  final String? trailing;
  final String? subtitle;
  final bool disabled;
}

enum _Step {
  hello,
  intro,
  source,
  motivation,
  proficiency,
  achieve,
  goal,
  notifications,
  start,
}

/// Duolingo-style first-run questionnaire ("Just 6 quick questions…").
class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  int _index = 0;
  String? _start;

  _Step get _step => _Step.values[_index];

  void _next() {
    if (_index == _Step.values.length - 1) {
      context.push('/create-profile');
    } else {
      setState(() => _index++);
    }
  }

  void _back() {
    if (_index == 0) {
      context.go('/welcome');
    } else {
      setState(() => _index--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);
    final showProgress = _index >= _Step.source.index;
    final progress =
        (_index - _Step.source.index + 1) /
        (_Step.values.length - _Step.source.index);

    Widget body;
    bool canContinue = true;
    String? cta;
    switch (_step) {
      case _Step.hello:
        body = _BigMascot(
          text: "Hi there! I'm ${mascot.name}!",
          pose: Pose.wave,
        );
      case _Step.intro:
        body = const _BigMascot(
          text: 'Just 6 quick questions before we start your first lesson!',
          pose: Pose.notes,
        );
      case _Step.source:
        canContinue = a.source != null;
        body = _Question(
          title: 'How did you hear about tiblingo?',
          choices: const [
            _Choice(
              'friends',
              'Friends/family',
              leading: Icon(Icons.groups_rounded, color: AppColors.orange),
            ),
            _Choice(
              'youtube',
              'YouTube',
              leading: Icon(Icons.smart_display_rounded, color: AppColors.red),
            ),
            _Choice(
              'social',
              'Facebook/Instagram',
              leading: Icon(Icons.public_rounded, color: AppColors.blue),
            ),
            _Choice(
              'tiktok',
              'TikTok',
              leading: Icon(Icons.music_note_rounded, color: AppColors.ink),
            ),
            _Choice(
              'search',
              'Google Search',
              leading: Icon(Icons.search_rounded, color: AppColors.brand),
            ),
            _Choice(
              'news',
              'News/article/blog',
              leading: Icon(Icons.newspaper_rounded, color: AppColors.muted),
            ),
            _Choice(
              'monastery',
              'Monastery, school or community',
              leading: Icon(
                Icons.temple_buddhist_rounded,
                color: AppColors.purple,
              ),
            ),
            _Choice(
              'other',
              'Other',
              leading: Icon(Icons.more_horiz_rounded, color: AppColors.faint),
            ),
          ],
          selected: a.source,
          onSelect: (v) => notifier.update((x) => x.source = v),
        );
      case _Step.motivation:
        canContinue = a.motivation != null;
        body = _Question(
          title: 'Why are you learning Tibetan?',
          choices: const [
            _Choice(
              'culture',
              'Connect with my culture',
              leading: Icon(Icons.diversity_3_rounded, color: AppColors.orange),
            ),
            _Choice(
              'family',
              'Talk with family',
              leading: Icon(
                Icons.family_restroom_rounded,
                color: AppColors.red,
              ),
            ),
            _Choice(
              'travel',
              'Prepare for travel',
              leading: Icon(
                Icons.flight_takeoff_rounded,
                color: AppColors.blue,
              ),
            ),
            _Choice(
              'dharma',
              'Read Buddhist texts',
              leading: Icon(
                Icons.auto_stories_rounded,
                color: AppColors.purple,
              ),
            ),
            _Choice(
              'school',
              'Support my education',
              leading: Icon(Icons.school_rounded, color: AppColors.brand),
            ),
            _Choice(
              'brain',
              'Spend time productively',
              leading: Icon(Icons.psychology_rounded, color: AppColors.gold),
            ),
            _Choice(
              'other',
              'Other',
              leading: Icon(Icons.more_horiz_rounded, color: AppColors.faint),
            ),
          ],
          selected: a.motivation,
          onSelect: (v) => notifier.update((x) => x.motivation = v),
        );
      case _Step.proficiency:
        canContinue = a.proficiency != null;
        body = _Question(
          title: 'How much Tibetan do you know?',
          choices: [
            for (final (i, label) in const [
              "I'm new to Tibetan",
              'I know some common words',
              'I can have basic conversations',
              'I can talk about various topics',
              'I can discuss most topics in detail',
            ].indexed)
              _Choice(i, label, leading: _SignalBars(level: i + 1)),
          ],
          selected: a.proficiency,
          onSelect: (v) => notifier.update((x) => x.proficiency = v),
        );
      case _Step.achieve:
        body = const _Achieve();
      case _Step.goal:
        canContinue = a.dailyGoalMin != null;
        body = _Question(
          title: "What's your daily learning goal?",
          choices: const [
            _Choice(3, '3 min / day', trailing: 'Casual'),
            _Choice(10, '10 min / day', trailing: 'Regular'),
            _Choice(15, '15 min / day', trailing: 'Serious'),
            _Choice(20, '20 min / day', trailing: 'Intense'),
          ],
          selected: a.dailyGoalMin,
          onSelect: (v) => notifier.update((x) => x.dailyGoalMin = v),
        );
      case _Step.notifications:
        body = const _Notifications();
        cta = 'Remind me to practice';
      case _Step.start:
        canContinue = _start != null;
        body = _Question(
          title: "Now let's find the best place to start!",
          choices: const [
            _Choice(
              'scratch',
              'Start from scratch',
              leading: Icon(
                Icons.menu_book_rounded,
                color: AppColors.brand,
                size: 32,
              ),
              subtitle: 'Take the easiest lesson of the Tibetan course',
            ),
            _Choice(
              'placement',
              'Find my level',
              leading: Icon(
                Icons.explore_rounded,
                color: AppColors.blue,
                size: 32,
              ),
              subtitle: 'Coming soon — let tiblingo recommend where to start',
              disabled: true,
            ),
          ],
          selected: _start,
          onSelect: (v) => setState(() => _start = v),
        );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.faint,
                      size: 28,
                    ),
                    onPressed: _back,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: showProgress
                        ? DuoProgressBar(value: progress)
                        : const SizedBox(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(key: ValueKey(_index), child: body),
              ),
            ),
            const Divider(height: 2, thickness: 2),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  DuoButton(
                    label: cta ?? 'Continue',
                    onPressed: !canContinue
                        ? null
                        : () {
                            if (_step == _Step.notifications) {
                              notifier.update((x) => x.notifications = true);
                            }
                            _next();
                          },
                  ),
                  if (_step == _Step.notifications)
                    DuoButton(
                      label: 'Not now',
                      style: DuoButtonStyle.ghost,
                      onPressed: () {
                        notifier.update((x) => x.notifications = false);
                        _next();
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BigMascot extends StatelessWidget {
  const _BigMascot({required this.text, this.pose = Pose.talk});

  final String text;
  final Pose pose;

  @override
  Widget build(BuildContext context) =>
      BigCharacterSays(text: text, characterKey: mascot.key, pose: pose);
}

class _Question<T> extends StatelessWidget {
  const _Question({
    required this.title,
    required this.choices,
    required this.selected,
    required this.onSelect,
  });

  final String title;
  final List<_Choice<T>> choices;
  final T? selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        CharacterSays(size: 84, pose: Pose.notes, child: BubbleText(title)),
        const SizedBox(height: 16),
        for (final c in choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OptionTile(
              selected: c.value == selected,
              disabled: c.disabled,
              onTap: () => onSelect(c.value),
              child: Row(
                children: [
                  if (c.leading != null) ...[
                    c.leading!,
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.label,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (c.subtitle != null)
                          Text(
                            c.subtitle!,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (c.trailing != null)
                    Text(
                      c.trailing!,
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
    );
  }
}

class _SignalBars extends StatelessWidget {
  const _SignalBars({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 1; i <= 4; i++)
            Container(
              width: 5,
              height: 6.0 + i * 4,
              decoration: BoxDecoration(
                color: i < level ? AppColors.blue : AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

class _Achieve extends StatelessWidget {
  const _Achieve();

  @override
  Widget build(BuildContext context) {
    const items = [
      (
        Icons.forum_rounded,
        AppColors.blue,
        'Converse with confidence',
        'Stress-free speaking and listening exercises',
      ),
      (
        Icons.translate_rounded,
        AppColors.purple,
        'Build a large vocabulary',
        'Common words and practical phrases',
      ),
      (
        Icons.edit_note_rounded,
        AppColors.orange,
        'Read Tibetan script',
        'Learn the alphabet one letter at a time',
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const CharacterSays(
          size: 84,
          pose: Pose.notes,
          child: BubbleText("Here's what you can achieve!"),
        ),
        const SizedBox(height: 20),
        for (final (icon, color, title, sub) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        sub,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Notifications extends StatelessWidget {
  const _Notifications();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const CharacterSays(
          size: 84,
          pose: Pose.notes,
          child: BubbleText(
            "I'll remind you to practice so it becomes a habit!",
          ),
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.snow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border, width: 2),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: CharacterImage(characterKey: mascot.key, size: 36),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'tiblingo',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Hi! It’s time for your daily Tibetan lesson 📚',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
