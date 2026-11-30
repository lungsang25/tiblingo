import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final res = error.response;
      if (res == null) {
        return ApiException(
          "Can't reach the tiblingo server. Check your connection.",
        );
      }
      final data = res.data;
      var message = 'Something went wrong (${res.statusCode}).';
      if (data is Map && data['detail'] != null) {
        final detail = data['detail'];
        if (detail is String) {
          message = detail;
        } else if (detail is List && detail.isNotEmpty && detail.first is Map) {
          message = (detail.first as Map)['msg']?.toString() ?? message;
        }
      }
      return ApiException(message, statusCode: res.statusCode);
    }
    return ApiException(error.toString());
  }

  @override
  String toString() => message;
}

/// Persists the JWT and keeps an in-memory copy for the request interceptor.
class TokenStore {
  TokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'tiblingo_token';
  final FlutterSecureStorage _storage;
  String? _token;

  String? get token => _token;

  // Secure storage can be unavailable (e.g. web served over plain HTTP on a LAN
  // IP, where WebCrypto is disabled). Fall back to an in-memory session then.

  Future<String?> load() async {
    try {
      return _token = await _storage.read(key: _key);
    } catch (_) {
      return _token;
    }
  }

  Future<void> save(String token) async {
    _token = token;
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {}
  }

  Future<void> clear() async {
    _token = null;
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}

final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore());

final dioProvider = Provider<Dio>((ref) {
  final tokens = ref.watch(tokenStoreProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      contentType: 'application/json',
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final t = tokens.token;
        if (t != null) options.headers['Authorization'] = 'Bearer $t';
        handler.next(options);
      },
    ),
  );
  return dio;
});
