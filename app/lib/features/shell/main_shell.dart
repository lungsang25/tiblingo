import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../widgets/stat_chip.dart';
import '../../widgets/tibetan_flag.dart';
import '../auth/auth_controller.dart';

/// Scaffold for the four main tabs: Home, Letters, Leaderboard, Practice.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const TopStatsBar(),
            const Divider(height: 2, thickness: 2),
            Expanded(child: shell),
          ],
        ),
      ),
      bottomNavigationBar: DuoBottomBar(
        index: shell.currentIndex,
        onTap: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}

class TopStatsBar extends ConsumerWidget {
  const TopStatsBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authControllerProvider).value;
    final stats = me?.stats;
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            InkWell(
              key: const Key('course-flag'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => _showProfileSheet(context, ref),
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: TibetanFlag(width: 34),
              ),
            ),
            StatChip(
              icon: Icons.local_fire_department_rounded,
              value: '${stats?.streak ?? 0}',
              color: (stats?.practicedToday ?? false)
                  ? AppColors.orange
                  : AppColors.faint,
              onTap: () => _toast(
                context,
                (stats?.practicedToday ?? false)
                    ? '${stats!.streak} day streak! Keep it up 🔥'
                    : 'Complete a lesson today to extend your streak',
              ),
            ),
            StatChip(
              icon: Icons.diamond_rounded,
              value: '${stats?.gems ?? 0}',
              color: AppColors.blue,
              onTap: () =>
                  _toast(context, 'Gems: earn them from treasure chests'),
            ),
            StatChip(
              icon: Icons.favorite_rounded,
              value: '${stats?.hearts ?? 0}',
              color: AppColors.red,
              onTap: () => _toast(
                context,
                'Hearts refill every day. Practice to earn one back!',
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toast(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
      );
  }

  void _showProfileSheet(BuildContext context, WidgetRef ref) {
    final me = ref.read(authControllerProvider).value;
    if (me == null) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: parseHex(me.user.avatarColor),
                    child: Text(
                      me.user.name.isEmpty
                          ? '?'
                          : me.user.name[0].toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          me.user.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          me.user.email,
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
              const SizedBox(height: 16),
              const Row(
                children: [
                  TibetanFlag(width: 28),
                  SizedBox(width: 10),
                  Text(
                    'Learning Tibetan',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${me.stats.xpTotal} total XP · ${me.dailyGoalMin} min daily goal',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('logout'),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(
                    'Log out',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.red,
                    side: const BorderSide(color: AppColors.border, width: 2),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ref.read(authControllerProvider.notifier).logout();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DuoBottomBar extends StatelessWidget {
  const DuoBottomBar({super.key, required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  static const _items = <(String, Widget)>[
    ('Home', Icon(Icons.home_rounded, color: AppColors.orange, size: 32)),
    (
      'Letters',
      // ཀ's ink is top-heavy (headline + hook, thin stem below), so its
      // geometric centre reads as too high next to the icons; nudge it down
      // (top padding inside a centred slot shifts it by half: 4px).
      Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          'ཀ',
          style: TextStyle(
            fontFamily: tibetanFont,
            fontSize: 26,
            height: 1.2,
            color: AppColors.purple,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
    (
      'Leaderboard',
      Icon(Icons.shield_rounded, color: AppColors.gold, size: 32),
    ),
    ('Speak', Icon(Icons.mic_rounded, color: AppColors.green, size: 32)),
    (
      'Practice',
      Icon(Icons.fitness_center_rounded, color: AppColors.blue, size: 30),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (final (i, (label, icon)) in _items.indexed)
                Expanded(
                  child: Semantics(
                    label: label,
                    selected: i == index,
                    button: true,
                    child: InkWell(
                      key: Key('tab-${label.toLowerCase()}'),
                      onTap: () => onTap(i),
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 60,
                          height: 50,
                          decoration: BoxDecoration(
                            color: i == index
                                ? AppColors.blueLight
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: i == index
                                  ? const Color(0xFF84D8FF)
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: Tooltip(message: label, child: icon),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
