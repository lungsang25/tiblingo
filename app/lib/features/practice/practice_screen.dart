import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/characters.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/character_image.dart';
import '../../widgets/duo_button.dart';
import '../../widgets/pressable.dart';

class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(wordsProvider).value ?? const <Word>[];
    final mistakes = ref.watch(mistakesProvider).value ?? const <Exercise>[];
    final unlocked = words.isNotEmpty;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(wordsProvider);
        ref.invalidate(mistakesProvider);
        await ref.read(wordsProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Practice Hub',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.purple,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Personalized practice',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        unlocked
                            ? 'Strengthen your skills and earn back a heart'
                            : 'Complete a lesson to unlock practice',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      DuoButton(
                        key: const Key('practice-start'),
                        label: 'Start +10 XP',
                        style: DuoButtonStyle.white,
                        color: AppColors.purple,
                        expand: false,
                        onPressed: unlocked
                            ? () => context.push('/session/practice')
                            : null,
                      ),
                    ],
                  ),
                ),
                CharacterImage(
                  characterKey: mascot.key,
                  pose: Pose.happy,
                  size: 96,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
            children: [
              _HubCard(
                key: const Key('hub-mistakes'),
                icon: Icons.replay_rounded,
                color: AppColors.red,
                title: 'Mistakes',
                subtitle: mistakes.isEmpty
                    ? 'No mistakes to fix'
                    : '${mistakes.length} to review',
                onTap: mistakes.isEmpty
                    ? null
                    : () => context.push('/session/practice?mode=mistakes'),
              ),
              _HubCard(
                key: const Key('hub-words'),
                icon: Icons.menu_book_rounded,
                color: AppColors.brand,
                title: 'Words',
                subtitle: '${words.length} words learned',
                onTap: () => context.push('/words'),
              ),
              const _HubCard(
                icon: Icons.headphones_rounded,
                color: AppColors.blue,
                title: 'Listen',
                subtitle: 'Coming soon',
              ),
              const _HubCard(
                icon: Icons.mic_rounded,
                color: AppColors.orange,
                title: 'Speak',
                subtitle: 'Coming soon',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Pressable3D(
      color: Colors.white,
      lipColor: AppColors.border,
      border: Border.all(color: AppColors.border, width: 2),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: (enabled ? color : AppColors.faint).withValues(
                  alpha: 0.15,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: enabled ? color : AppColors.faint),
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
