import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../data/models.dart';
import '../../data/repository.dart';

/// Current signed-in learner, or null when signed out.
class AuthController extends AsyncNotifier<Me?> {
  TiblingoRepository get _repo => ref.read(repositoryProvider);
  TokenStore get _tokens => ref.read(tokenStoreProvider);

  @override
  Future<Me?> build() async {
    final token = await _tokens.load();
    if (token == null) return _devAutoLogin();
    try {
      return await _repo.me();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _tokens.clear();
        return _devAutoLogin();
      }
      rethrow;
    }
  }

  /// Debug-only: sign in with the DEV_EMAIL/DEV_PASSWORD account, if given.
  Future<Me?> _devAutoLogin() async {
    final dev = devLogin;
    if (dev == null) return null;
    try {
      final (token, me) = await _repo.login(dev.email, dev.password);
      await _tokens.save(token);
      return me;
    } catch (_) {
      return null; // wrong credentials / backend down → normal signed-out flow
    }
  }

  Future<void> login(String email, String password) async {
    final (token, me) = await _repo.login(email.trim(), password);
    await _tokens.save(token);
    state = AsyncData(me);
  }

  Future<void> register({
    required String email,
    required String password,
    required String name,
    int? age,
    required OnboardingAnswers onboarding,
  }) async {
    final (token, me) = await _repo.register(
      email: email.trim(),
      password: password,
      name: name.trim(),
      age: age,
      onboarding: onboarding,
    );
    await _tokens.save(token);
    state = AsyncData(me);
  }

  Future<void> logout() async {
    await _tokens.clear();
    state = const AsyncData(null);
  }

  Future<void> refreshMe() async {
    final me = await _repo.me();
    state = AsyncData(me);
  }

  void applyStats(Stats stats) {
    final me = state.value;
    if (me != null) state = AsyncData(me.copyWith(stats: stats));
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, Me?>(
  AuthController.new,
);

/// Id of the signed-in user; data providers watch this so they refetch per account.
final currentUserIdProvider = Provider<int?>(
  (ref) => ref.watch(authControllerProvider.select((s) => s.value?.user.id)),
);
