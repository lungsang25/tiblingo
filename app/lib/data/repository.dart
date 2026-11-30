import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import 'models.dart';

/// All calls to the FastAPI backend. Errors surface as [ApiException].
class TiblingoRepository {
  TiblingoRepository(this._dio);

  final Dio _dio;

  Future<T> _call<T>(
    Future<Response<dynamic>> Function() request,
    T Function(dynamic data) parse,
  ) async {
    try {
      final res = await request();
      return parse(res.data);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<(String, Me)> register({
    required String email,
    required String password,
    required String name,
    int? age,
    required OnboardingAnswers onboarding,
  }) => _call(
    () => _dio.post(
      '/auth/register',
      data: {
        'email': email,
        'password': password,
        'name': name,
        'age': age,
        'onboarding': onboarding.toJson(),
      },
    ),
    (d) => (d['access_token'] as String, Me.fromJson(d['me'] as Json)),
  );

  Future<(String, Me)> login(String email, String password) => _call(
    () =>
        _dio.post('/auth/login', data: {'email': email, 'password': password}),
    (d) => (d['access_token'] as String, Me.fromJson(d['me'] as Json)),
  );

  Future<Me> me() =>
      _call(() => _dio.get('/me'), (d) => Me.fromJson(d as Json));

  Future<Course> course() =>
      _call(() => _dio.get('/course'), (d) => Course.fromJson(d as Json));

  Future<LessonDetail> lesson(int id) => _call(
    () => _dio.get('/lessons/$id'),
    (d) => LessonDetail.fromJson(d as Json),
  );

  Future<Reward> completeLesson(
    int id, {
    required int correct,
    required int total,
    required int durationSec,
    int heartsLost = 0,
    bool failed = false,
    List<int> mistakeIds = const [],
  }) => _call(
    () => _dio.post(
      '/lessons/$id/complete',
      data: {
        'correct': correct,
        'total': total,
        'duration_sec': durationSec,
        'hearts_lost': heartsLost,
        'failed': failed,
        'mistake_exercise_ids': mistakeIds,
      },
    ),
    (d) => Reward.fromJson(d as Json),
  );

  String _jumpPath(int unitId, int? sectionId) =>
      sectionId == null ? '/units/$unitId' : '/sections/$sectionId';

  /// Test questions for jumping ahead to [unitId], or to a whole section
  /// when [sectionId] is set.
  Future<Session> jumpSession(int unitId, {int? sectionId}) => _call(
    () => _dio.post('${_jumpPath(unitId, sectionId)}/jump/session'),
    (d) => Session.fromJson(d as Json),
  );

  Future<JumpResult> completeJump(
    int unitId, {
    int? sectionId,
    required int correct,
    required int total,
    required int durationSec,
    List<int> mistakeIds = const [],
  }) => _call(
    () => _dio.post(
      '${_jumpPath(unitId, sectionId)}/jump/complete',
      data: {
        'correct': correct,
        'total': total,
        'duration_sec': durationSec,
        'mistake_exercise_ids': mistakeIds,
      },
    ),
    (d) => JumpResult.fromJson(d as Json),
  );

  Future<List<Letter>> letters() => _call(
    () => _dio.get('/letters'),
    (d) => (d as List).map((e) => Letter.fromJson(e as Json)).toList(),
  );

  Future<Session> lettersSession() => _call(
    () => _dio.post('/letters/practice/session'),
    (d) => Session.fromJson(d as Json),
  );

  Future<Reward> completeLetters(List<(int, bool)> results, int durationSec) =>
      _call(
        () => _dio.post(
          '/letters/practice/complete',
          data: {
            'duration_sec': durationSec,
            'results': [
              for (final (id, ok) in results) {'letter_id': id, 'correct': ok},
            ],
          },
        ),
        (d) => Reward.fromJson(d as Json),
      );

  Future<Leaderboard> leaderboard() => _call(
    () => _dio.get('/leaderboard/current'),
    (d) => Leaderboard.fromJson(d as Json),
  );

  Future<Session> practiceSession(String mode) => _call(
    () => _dio.post('/practice/session', data: {'mode': mode}),
    (d) => Session.fromJson(d as Json),
  );

  Future<Reward> completePractice({
    required List<int> correctIds,
    required List<int> mistakeIds,
    required int durationSec,
  }) => _call(
    () => _dio.post(
      '/practice/complete',
      data: {
        'duration_sec': durationSec,
        'correct_exercise_ids': correctIds,
        'mistake_exercise_ids': mistakeIds,
      },
    ),
    (d) => Reward.fromJson(d as Json),
  );

  Future<List<Exercise>> mistakes() => _call(
    () => _dio.get('/practice/mistakes'),
    (d) => (d as List)
        .map((e) => Exercise.fromJson((e as Json)['exercise'] as Json))
        .toList(),
  );

  Future<List<Word>> words() => _call(
    () => _dio.get('/practice/words'),
    (d) => (d as List).map((e) => Word.fromJson(e as Json)).toList(),
  );
}

final repositoryProvider = Provider<TiblingoRepository>(
  (ref) => TiblingoRepository(ref.watch(dioProvider)),
);
