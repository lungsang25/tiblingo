import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';

/// Answers collected during first-run onboarding; sent along with registration.
class OnboardingNotifier extends Notifier<OnboardingAnswers> {
  @override
  OnboardingAnswers build() => OnboardingAnswers();

  void update(void Function(OnboardingAnswers a) change) {
    final next = OnboardingAnswers()
      ..source = state.source
      ..motivation = state.motivation
      ..proficiency = state.proficiency
      ..dailyGoalMin = state.dailyGoalMin
      ..notifications = state.notifications;
    change(next);
    state = next;
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, OnboardingAnswers>(
      OnboardingNotifier.new,
    );
