import 'package:flutter/foundation.dart';

const _envBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Base URL of the tiblingo FastAPI backend.
///
/// Override with `--dart-define=API_BASE_URL=http://host:8000`.
/// Defaults: Android emulator → host machine via 10.0.2.2, everything else → localhost.
String get apiBaseUrl {
  if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://localhost:8000';
}

const _devEmail = String.fromEnvironment('DEV_EMAIL');
const _devPassword = String.fromEnvironment('DEV_PASSWORD');

/// Development shortcut: debug builds started with `DEV_EMAIL`/`DEV_PASSWORD`
/// (e.g. `flutter run --dart-define-from-file=dev.json`) sign in automatically
/// and skip the splash delay, so a restart lands straight on Home.
/// Always null in release/profile builds.
({String email, String password})? get devLogin =>
    kDebugMode && _devEmail.isNotEmpty && _devPassword.isNotEmpty
    ? (email: _devEmail, password: _devPassword)
    : null;
