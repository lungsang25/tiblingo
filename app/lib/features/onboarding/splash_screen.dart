import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/characters.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/providers.dart';
import '../../widgets/character_image.dart';
import '../../widgets/duo_button.dart';
import '../auth/auth_controller.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _minTimeElapsed = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    final delay = devLogin != null
        ? Duration.zero
        : const Duration(milliseconds: 1400);
    Future.delayed(delay, () {
      if (mounted) setState(() => _minTimeElapsed = true);
    });
  }

  Future<void> _leave(bool signedIn) async {
    if (!signedIn) return context.go('/welcome');
    int? lessonId;
    if (devOpenLesson) {
      try {
        lessonId = (await ref.read(courseProvider.future)).currentLessonId;
      } catch (_) {} // course didn't load: land on Home as usual
    }
    if (!mounted) return;
    context.go('/home');
    if (lessonId != null) context.push('/lesson/$lessonId');
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    if (_minTimeElapsed && auth.hasValue && !_leaving) {
      _leaving = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _leave(auth.value != null),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.brand,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              const Spacer(),
              CharacterImage(
                characterKey: mascot.key,
                pose: Pose.happy,
                size: 160,
              ),
              const SizedBox(height: 16),
              const Text(
                'tiblingo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const Spacer(),
              if (auth.hasError) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    "Can't reach the tiblingo server.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: DuoButton(
                    label: 'Try again',
                    style: DuoButtonStyle.white,
                    onPressed: () => ref.invalidate(authControllerProvider),
                  ),
                ),
              ] else
                const Padding(
                  padding: EdgeInsets.only(bottom: 48),
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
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
