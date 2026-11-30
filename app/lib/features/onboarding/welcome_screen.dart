import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/characters.dart';
import '../../core/theme.dart';
import '../../widgets/character_image.dart';
import '../../widgets/duo_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              const Spacer(flex: 2),
              CharacterImage(
                characterKey: mascot.key,
                pose: Pose.idle,
                size: 200,
              ),
              const SizedBox(height: 20),
              const Text(
                'tiblingo',
                style: TextStyle(
                  color: AppColors.brand,
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'The free, fun, and effective way\nto learn Tibetan!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                  height: 1.35,
                ),
              ),
              const Spacer(flex: 3),
              DuoButton(
                label: 'Get started',
                onPressed: () => context.go('/onboarding'),
              ),
              const SizedBox(height: 12),
              DuoButton(
                label: 'I already have an account',
                style: DuoButtonStyle.secondary,
                onPressed: () => context.push('/login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
