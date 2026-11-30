import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/login_screen.dart';
import '../features/home/guidebook_screen.dart';
import '../features/home/home_screen.dart';
import '../features/jump/jump_result_screen.dart';
import '../features/jump/jump_screen.dart';
import '../features/leaderboard/leaderboard_screen.dart';
import '../features/lesson/complete_screen.dart';
import '../features/lesson/session_screen.dart';
import '../features/letters/letters_screen.dart';
import '../features/onboarding/create_profile_screen.dart';
import '../features/onboarding/onboarding_flow.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/practice/practice_screen.dart';
import '../features/practice/words_screen.dart';
import '../features/shell/main_shell.dart';
import '../features/speak/speak_screen.dart';

const _publicRoutes = {
  '/splash',
  '/welcome',
  '/onboarding',
  '/create-profile',
  '/login',
};

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loc = state.matchedLocation;
      if (loc == '/splash' || !auth.hasValue) return null;
      final signedIn = auth.value != null;
      if (!signedIn && !_publicRoutes.contains(loc)) return '/welcome';
      if (signedIn && _publicRoutes.contains(loc)) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingFlow()),
      GoRoute(
        path: '/create-profile',
        builder: (_, _) => const CreateProfileScreen(),
      ),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/letters',
                builder: (_, _) => const LettersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/leaderboard',
                builder: (_, _) => const LeaderboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/speak', builder: (_, _) => const SpeakScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/practice',
                builder: (_, _) => const PracticeScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/lesson/:id',
        builder: (_, state) => SessionScreen(
          spec: LessonSpec(int.parse(state.pathParameters['id']!)),
        ),
      ),
      GoRoute(
        path: '/session/practice',
        builder: (_, state) => SessionScreen(
          spec: PracticeSpec(state.uri.queryParameters['mode'] ?? 'mixed'),
        ),
      ),
      GoRoute(
        path: '/session/letters',
        builder: (_, _) => const SessionScreen(spec: LettersSpec()),
      ),
      GoRoute(
        path: '/jump/section/:sectionId',
        builder: (_, state) => JumpScreen(
          sectionId: int.parse(state.pathParameters['sectionId']!),
        ),
      ),
      GoRoute(
        path: '/jump/:unitId',
        builder: (_, state) =>
            JumpScreen(unitId: int.parse(state.pathParameters['unitId']!)),
      ),
      GoRoute(
        path: '/session/jump',
        builder: (_, state) => SessionScreen(spec: state.extra! as JumpSpec),
      ),
      GoRoute(
        path: '/jump-result',
        builder: (_, state) =>
            JumpResultScreen(outcome: state.extra! as JumpOutcome),
      ),
      GoRoute(
        path: '/complete',
        builder: (_, state) =>
            CompleteScreen(result: state.extra! as CompletionResult),
      ),
      GoRoute(
        path: '/guidebook',
        builder: (_, state) =>
            GuidebookScreen(unit: state.extra! as CourseUnit),
      ),
      GoRoute(path: '/words', builder: (_, _) => const WordsScreen()),
    ],
  );
});
