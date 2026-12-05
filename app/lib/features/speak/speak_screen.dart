import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../widgets/duo_button.dart';

class SpeakScreen extends StatelessWidget {
  const SpeakScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.mic_rounded,
                  size: 120,
                  color: AppColors.green,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      size: 24,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Unlock Speaking!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            const Text(
              'Subscribe to practice speaking Tibetan with instant feedback on your pronunciation.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 24),
            const _Benefit(
              Icons.record_voice_over_rounded,
              'Speaking exercises',
            ),
            const _Benefit(Icons.graphic_eq_rounded, 'Pronunciation feedback'),
            const _Benefit(Icons.all_inclusive_rounded, 'Unlimited practice'),
            const SizedBox(height: 24),
            DuoButton(
              label: 'Subscribe to unlock',
              onPressed: () {
                // TODO: hook up in-app purchase / subscription flow.
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Subscriptions coming soon')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.green, size: 26),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
