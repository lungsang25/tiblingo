import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/audio_clips.dart';
import '../../core/media.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/duo_button.dart';
import '../../widgets/pressable.dart';
import '../../widgets/progress_bar.dart';

class LettersScreen extends ConsumerWidget {
  const LettersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final letters = ref.watch(lettersProvider);
    return letters.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: TextButton(
          onPressed: () => ref.invalidate(lettersProvider),
          child: Text('$e\nTap to retry', textAlign: TextAlign.center),
        ),
      ),
      data: (letters) {
        final consonants = letters
            .where((l) => l.category == 'consonant')
            .toList();
        final vowels = letters.where((l) => l.category == 'vowel').toList();
        return RefreshIndicator(
          onRefresh: () => ref.refresh(lettersProvider.future),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                sliver: SliverList.list(
                  children: [
                    const Text(
                      "Let's learn Tibetan letters!",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Get to know the Tibetan alphabet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 18),
                    DuoButton(
                      key: const Key('learn-letters'),
                      label: 'Learn the letters',
                      onPressed: () => context.push('/session/letters'),
                    ),
                  ],
                ),
              ),
              ..._section(
                'Consonants',
                '${consonants.length} letters',
                consonants,
                context,
              ),
              ..._section('Vowels', 'Vowel signs shown on ཨ', vowels, context),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _section(
    String title,
    String subtitle,
    List<Letter> letters,
    BuildContext context,
  ) => [
    SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      sliver: SliverToBoxAdapter(
        child: Row(
          children: [
            const Expanded(child: Divider(thickness: 2)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.faint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Expanded(child: Divider(thickness: 2)),
          ],
        ),
      ),
    ),
    SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid.count(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.82,
        children: [for (final l in letters) _LetterTile(letter: l)],
      ),
    ),
  ];
}

class _LetterTile extends StatelessWidget {
  const _LetterTile({required this.letter});

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    return Pressable3D(
      key: Key('letter-${letter.wylie}'),
      color: Colors.white,
      lipColor: AppColors.border,
      border: Border.all(color: AppColors.border, width: 2),
      lip: 3,
      onTap: () => _showDetail(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Text(letter.char, style: tibetanStyle(size: 28)),
            Text(
              letter.wylie,
              style: const TextStyle(
                color: AppColors.faint,
                fontWeight: FontWeight.w700,
              ),
            ),
            DuoProgressBar(
              value: letter.strength,
              color: AppColors.gold,
              height: 8,
            ),
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true, // as tall as its content, also on short screens
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LetterSheet(letter: letter),
    );
  }
}

/// A letter up close: its recording and the learner's mastery.
class _LetterSheet extends StatefulWidget {
  const _LetterSheet({required this.letter});

  final Letter letter;

  @override
  State<_LetterSheet> createState() => _LetterSheetState();
}

class _LetterSheetState extends State<_LetterSheet> {
  final _clips = AudioClips();
  bool _missing = false; // tapped, but there is no recording yet

  String get _path => Media.audio(widget.letter.audio);

  @override
  void initState() {
    super.initState();
    _clips.preload([_path]);
  }

  @override
  void dispose() {
    _clips.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    final ok = await _clips.play(_path);
    if (mounted) setState(() => _missing = !ok);
  }

  @override
  Widget build(BuildContext context) {
    final letter = widget.letter;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(letter.char, style: tibetanStyle(size: 88)),
            Text(
              letter.wylie,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              letter.category == 'vowel' ? 'Vowel' : 'Consonant',
              style: const TextStyle(
                color: AppColors.faint,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            IconButton.filled(
              key: const Key('play-letter'),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.blue,
                padding: const EdgeInsets.all(14),
              ),
              icon: const Icon(
                Icons.volume_up_rounded,
                color: Colors.white,
                size: 30,
              ),
              onPressed: _play,
            ),
            if (_missing) ...[
              const SizedBox(height: 8),
              const Text(
                'Letter audio is coming soon.',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'Mastery',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DuoProgressBar(
                    value: letter.strength,
                    color: AppColors.gold,
                    height: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
