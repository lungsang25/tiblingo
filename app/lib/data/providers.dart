import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth_controller.dart';
import 'models.dart';
import 'repository.dart';

final courseProvider = FutureProvider<Course>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(repositoryProvider).course();
});

final lettersProvider = FutureProvider<List<Letter>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(repositoryProvider).letters();
});

final leaderboardProvider = FutureProvider<Leaderboard>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(repositoryProvider).leaderboard();
});

final mistakesProvider = FutureProvider<List<Exercise>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(repositoryProvider).mistakes();
});

final wordsProvider = FutureProvider<List<Word>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(repositoryProvider).words();
});

/// Call after any activity that changes progress (lesson, practice, letters).
void refreshProgress(WidgetRef ref) {
  ref.invalidate(courseProvider);
  ref.invalidate(lettersProvider);
  ref.invalidate(leaderboardProvider);
  ref.invalidate(mistakesProvider);
  ref.invalidate(wordsProvider);
}
