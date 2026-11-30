import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/characters.dart';
import '../../core/theme.dart';
import '../../widgets/character_image.dart';
import '../../widgets/duo_button.dart';
import '../../widgets/pressable.dart';
import 'session_screen.dart';

class CompleteScreen extends StatelessWidget {
  const CompleteScreen({super.key, required this.result});

  final CompletionResult result;

  @override
  Widget build(BuildContext context) {
    final pct = (result.accuracy * 100).round();
    final m = result.duration.inMinutes;
    final s = (result.duration.inSeconds % 60).toString().padLeft(2, '0');
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Spacer(),
              CharacterImage(
                key: const Key('complete-character'),
                characterKey: mascot.key,
                pose: result.allHardCorrect ? Pose.perfect : Pose.cheer,
                size: 220,
              ),
              const SizedBox(height: 20),
              Text(
                result.allHardCorrect ? 'Perfect!' : result.title,
                style: const TextStyle(
                  color: AppColors.gold,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (result.allHardCorrect) ...[
                const SizedBox(height: 8),
                const Text(
                  'You make this look easy',
                  key: Key('complete-subtitle'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              Row(
                children: [
                  _StatCard(
                    label: result.gems > 0 ? 'GEMS' : 'TOTAL XP',
                    value: result.gems > 0 ? '${result.gems}' : '${result.xp}',
                    icon: result.gems > 0
                        ? Icons.diamond_rounded
                        : Icons.bolt_rounded,
                    color: AppColors.gold,
                  ),
                  const SizedBox(width: 10),
                  _StatCard(
                    label: pct == 100
                        ? 'AMAZING'
                        : (pct >= 90 ? 'GREAT' : 'GOOD'),
                    value: '$pct%',
                    icon: Icons.track_changes_rounded,
                    color: AppColors.green,
                  ),
                  const SizedBox(width: 10),
                  _StatCard(
                    // Quick lessons are "speedy"; longer ones "committed".
                    label: result.duration.inSeconds < 60
                        ? 'SPEEDY'
                        : 'COMMITTED',
                    value: '$m:$s',
                    icon: Icons.timer_rounded,
                    color: AppColors.blue,
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  _ShareButton(text: _shareText(pct)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DuoButton(
                      key: const Key('complete-continue'),
                      label: 'Claim XP',
                      style: DuoButtonStyle.blue,
                      onPressed: () => context.go(result.returnTo),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shareText(int pct) =>
      'I just finished a Tibetan lesson on Tiblingo: '
      '+${result.xp} XP, $pct% accuracy!';
}

/// Square white button with a share icon, left of CLAIM XP. Copies a short
/// brag to the clipboard (no native share sheet yet).
class _ShareButton extends StatelessWidget {
  const _ShareButton({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Pressable3D(
      key: const Key('complete-share'),
      color: Colors.white,
      lipColor: AppColors.border,
      border: Border.all(color: AppColors.border, width: 2),
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: text));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Copied! Paste it to share.')),
        );
      },
      child: const SizedBox(
        width: 56,
        height: 50,
        child: Icon(Icons.ios_share_rounded, color: AppColors.blue, size: 26),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(2),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: color, size: 22),
                  const SizedBox(width: 4),
                  Text(
                    value,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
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
