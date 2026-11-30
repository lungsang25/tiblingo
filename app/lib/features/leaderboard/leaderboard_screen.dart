import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/duo_button.dart';

const _tierColors = [
  Color(0xFFCD7F32), // Bronze
  Color(0xFFAFC4D6), // Silver
  Color(0xFFFFC800), // Gold
  Color(0xFF1CB0F6), // Sapphire
  Color(0xFFFF4B4B), // Ruby
  Color(0xFF00CD9C), // Emerald
  Color(0xFFCE82FF), // Amethyst
  Color(0xFFF5E6D3), // Pearl
  Color(0xFF3C3C3C), // Obsidian
  Color(0xFF8EE3FF), // Diamond
];

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(leaderboardProvider);
    return board.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: TextButton(
          onPressed: () => ref.invalidate(leaderboardProvider),
          child: Text('$e\nTap to retry', textAlign: TextAlign.center),
        ),
      ),
      data: (b) => b.locked ? _Locked(board: b) : _Board(board: b),
    );
  }
}

class _TierBadge extends StatelessWidget {
  const _TierBadge({
    required this.tier,
    required this.size,
    this.locked = false,
  });

  final int tier;
  final double size;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final color = locked
        ? AppColors.locked
        : _tierColors[tier % _tierColors.length];
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.shield_rounded, size: size, color: color),
        if (locked)
          Icon(
            Icons.lock_rounded,
            size: size * 0.35,
            color: AppColors.lockedDark,
          ),
      ],
    );
  }
}

class _Locked extends StatelessWidget {
  const _Locked({required this.board});

  final Leaderboard board;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _TierBadge(tier: 0, size: 120, locked: true),
            const SizedBox(height: 16),
            const Text(
              'Unlock Leaderboards!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete ${board.lessonsNeeded} more lesson${board.lessonsNeeded == 1 ? '' : 's'} to start competing',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 24),
            DuoButton(
              label: 'Start a lesson',
              style: DuoButtonStyle.blue,
              onPressed: () => context.go('/home'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Board extends ConsumerWidget {
  const _Board({required this.board});

  final Leaderboard board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = board.entries.length;
    final demoteFrom = board.demotionCount > 0
        ? n - board.demotionCount
        : n + 1;
    return RefreshIndicator(
      onRefresh: () => ref.refresh(leaderboardProvider.future),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const SizedBox(height: 16),
          SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (
                  var t = (board.tier - 2).clamp(0, 9);
                  t <= (board.tier + 2).clamp(0, 9);
                  t++
                )
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _TierBadge(
                      tier: t,
                      size: t == board.tier ? 60 : 40,
                      locked: t > board.tier,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${board.tierName} League',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            board.promotionCount > 0
                ? 'Top ${board.promotionCount} advance to the next league'
                : 'You are in the top league!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${board.daysLeft} day${board.daysLeft == 1 ? '' : 's'}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.gold,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(thickness: 2, height: 2),
          for (final e in board.entries) ...[
            if (board.promotionCount > 0 && e.rank == board.promotionCount + 1)
              const _Zone(
                label: 'PROMOTION ZONE',
                color: AppColors.green,
                icon: Icons.arrow_upward_rounded,
              ),
            if (e.rank == demoteFrom + 1)
              const _Zone(
                label: 'DEMOTION ZONE',
                color: AppColors.red,
                icon: Icons.arrow_downward_rounded,
              ),
            _Row(
              entry: e,
              promoted: e.rank <= board.promotionCount,
              demoted: e.rank > demoteFrom,
            ),
          ],
        ],
      ),
    );
  }
}

class _Zone extends StatelessWidget {
  const _Zone({required this.label, required this.color, required this.icon});

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(width: 6),
          Icon(icon, color: color, size: 18),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.entry,
    required this.promoted,
    required this.demoted,
  });

  final LeaderboardEntry entry;
  final bool promoted;
  final bool demoted;

  @override
  Widget build(BuildContext context) {
    final rankColor = switch (entry.rank) {
      1 => AppColors.gold,
      2 => const Color(0xFFAFC4D6),
      3 => const Color(0xFFCD7F32),
      _ => null,
    };
    return Container(
      key: entry.isMe ? const Key('leaderboard-me') : null,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: entry.isMe ? AppColors.blueLight : null,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: rankColor != null
                ? Icon(Icons.emoji_events_rounded, color: rankColor)
                : Text(
                    '${entry.rank}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: promoted
                          ? AppColors.green
                          : (demoted ? AppColors.red : AppColors.muted),
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 22,
            backgroundColor: parseHex(entry.avatarColor),
            child: Text(
              entry.name.isEmpty ? '?' : entry.name[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              entry.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: entry.isMe ? AppColors.blue : AppColors.ink,
              ),
            ),
          ),
          Text(
            '${entry.xp} XP',
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
