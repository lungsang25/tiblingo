import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/app.dart';
import 'package:tiblingo/core/api_client.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/data/repository.dart';

class FakeTokenStore extends TokenStore {
  FakeTokenStore([this._stored]);

  String? _stored;

  @override
  String? get token => _stored;

  @override
  Future<String?> load() async => _stored;

  @override
  Future<void> save(String token) async => _stored = token;

  @override
  Future<void> clear() async => _stored = null;
}

Json _stats({int xp = 0, int hearts = 5, int streak = 0}) => {
  'xp_total': xp,
  'gems': 500,
  'hearts': hearts,
  'max_hearts': 5,
  'streak': streak,
  'practiced_today': streak > 0,
};

Me fakeMe({int xp = 0, int streak = 0}) => Me.fromJson({
  'user': {
    'id': 1,
    'email': 'learner@example.com',
    'name': 'Learner',
    'age': 20,
    'avatar_color': '#1CB0F6',
    'created_at': '2026-11-19T00:00:00Z',
  },
  'stats': _stats(xp: xp, streak: streak),
  'daily_goal_min': 10,
});

Json _lesson(
  int id,
  int order,
  String kind,
  String status, {
  int partsDone = 0,
}) => {
  'id': id,
  'order': order,
  'kind': kind,
  'title': 'Lesson $order',
  'xp_reward': 10,
  'status': status,
  'parts': kind == 'lesson' ? 4 : 1,
  'parts_done': partsDone,
};

/// [firstPartsDone]: plays done of the first lesson while it's current.
Course fakeCourse({bool firstDone = false, int firstPartsDone = 0}) =>
    Course.fromJson({
      'current_lesson_id': firstDone ? 2 : 1,
      'sections': [
        {
          'id': 1,
          'order': 1,
          'title': 'Section 1',
          'description': 'Rookie',
          'locked': false,
          'units': [
            {
              'id': 1,
              'order': 1,
              'title': 'Form basic sentences',
              'title_bo': '',
              'color': '#D4823C',
              'character_key': 'host1',
              'guidebook': [],
              'lessons': [
                _lesson(
                  1,
                  1,
                  'lesson',
                  firstDone ? 'completed' : 'current',
                  partsDone: firstDone ? 4 : firstPartsDone,
                ),
                _lesson(2, 2, 'lesson', firstDone ? 'current' : 'locked'),
                _lesson(3, 3, 'chest', 'locked'),
              ],
            },
            {
              'id': 2,
              'order': 2,
              'title': 'Talk about food',
              'title_bo': '',
              'color': '#CE82FF',
              'character_key': 'host2',
              'guidebook': [],
              'lessons': [_lesson(4, 1, 'lesson', 'locked')],
            },
            {
              'id': 3,
              'order': 3,
              'title': 'Form the plural',
              'title_bo': '',
              'color': '#1CB0F6',
              'character_key': 'host3',
              'guidebook': [],
              'lessons': [_lesson(5, 1, 'lesson', 'locked')],
            },
          ],
        },
        {
          'id': 2,
          'order': 2,
          'title': 'Section 2',
          'description': 'Learn words, phrases, and grammar concepts for basic interactions',
          'locked': true,
          'units': [
            {
              'id': 3,
              'order': 1,
              'title': 'Order at a restaurant',
              'title_bo': '',
              'color': '#00CD9C',
              'character_key': 'host1',
              'guidebook': [],
              'lessons': [],
            },
          ],
        },
      ],
    });

LessonDetail fakeLesson() => LessonDetail.fromJson({
  'id': 1,
  'kind': 'lesson',
  'title': 'Lesson 1',
  'xp_reward': 10,
  'unit_title': 'Form basic sentences',
  'character_key': 'host1',
  'exercises': [
    {
      'id': 11,
      'type': 'select_meaning',
      'prompt': 'What does this mean?',
      'payload': {
        'tibetan': 'ང',
        'wylie': 'nga',
        'options': ['you', 'I', 'he'],
        'answer': 'I',
      },
    },
    {
      'id': 12,
      'type': 'translate',
      'prompt': 'Write this in Tibetan',
      'payload': {
        'direction': 'en_bo',
        'source': 'I am a student',
        'tokens': ['ཡིན།', 'ང་', 'སློབ་ཕྲུག་'],
        'answer': ['ང་', 'སློབ་ཕྲུག་', 'ཡིན།'],
      },
    },
  ],
});

Json _meaning(int id, String bo, String answer) => {
  'id': id,
  'type': 'select_meaning',
  'prompt': 'What does this mean?',
  'payload': {
    'tibetan': bo,
    'wylie': '',
    'options': ['I', 'you', 'he'],
    'answer': answer,
  },
};

/// Jump test: 3 questions, fails at 2 mistakes. Answers: I, you, he.
Session fakeJumpSession() => Session.fromJson({
  'title': 'Jump to Unit 2',
  'max_mistakes': 2,
  'exercises': [
    _meaning(21, 'ང', 'I'),
    _meaning(22, 'ཁྱེད་རང', 'you'),
    _meaning(23, 'ཁོ', 'he'),
  ],
});

class FakeRepo extends Fake implements TiblingoRepository {
  bool firstDone = false;
  ({int unitId, int correct, int total, List<int> mistakes})? jumped;
  int? jumpSessionUnit;
  Json? registeredOnboarding;
  ({int correct, int total, List<int> mistakes})? completed;
  int? completedDurationSec;

  @override
  Future<(String, Me)> register({
    required String email,
    required String password,
    required String name,
    int? age,
    required OnboardingAnswers onboarding,
  }) async {
    registeredOnboarding = onboarding.toJson();
    return ('token', fakeMe());
  }

  @override
  Future<Me> me() async => fakeMe();

  @override
  Future<Course> course() async =>
      fakeCourse(firstDone: firstDone, firstPartsDone: firstPartsDone);

  int firstPartsDone = 0;

  /// Replaces [fakeLesson] when set.
  LessonDetail? lessonDetail;

  @override
  Future<LessonDetail> lesson(int id) async => lessonDetail ?? fakeLesson();

  @override
  Future<Reward> completeLesson(
    int id, {
    required int correct,
    required int total,
    required int durationSec,
    int heartsLost = 0,
    bool failed = false,
    List<int> mistakeIds = const [],
  }) async {
    completed = (correct: correct, total: total, mistakes: mistakeIds);
    completedDurationSec = durationSec;
    firstDone = true;
    return Reward.fromJson({
      'xp_earned': 15,
      'gems_earned': 0,
      'stats': _stats(xp: 15, streak: 1),
    });
  }

  /// Section of the last jump test opened / submitted, if it was a section.
  int? jumpSessionSection;
  int? jumpedSection;

  /// Replaces [fakeJumpSession] when set.
  Session? jumpSessionOverride;

  @override
  Future<Session> jumpSession(int unitId, {int? sectionId}) async {
    jumpSessionUnit = unitId;
    jumpSessionSection = sectionId;
    return jumpSessionOverride ?? fakeJumpSession();
  }

  @override
  Future<JumpResult> completeJump(
    int unitId, {
    int? sectionId,
    required int correct,
    required int total,
    required int durationSec,
    List<int> mistakeIds = const [],
  }) async {
    jumpedSection = sectionId;
    jumped = (
      unitId: unitId,
      correct: correct,
      total: total,
      mistakes: mistakeIds,
    );
    final passed = total - correct < 2;
    return JumpResult.fromJson({
      'passed': passed,
      'xp_earned': passed ? 20 : 0,
      'stats': _stats(xp: passed ? 20 : 0),
    });
  }

  @override
  Future<List<Letter>> letters() async => [];

  @override
  Future<Leaderboard> leaderboard() async => Leaderboard.fromJson({
    'locked': true,
    'lessons_needed': 1,
    'tier': 0,
    'tier_name': '',
    'tiers': [],
    'days_left': 0,
    'promotion_count': 0,
    'demotion_count': 0,
    'entries': [],
  });

  @override
  Future<List<Exercise>> mistakes() async => [];

  @override
  Future<List<Word>> words() async => [];
}

/// Pumps the whole app at phone size with the backend faked out.
Future<FakeRepo> pumpApp(WidgetTester tester, {String? token}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final repo = FakeRepo();
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        tokenStoreProvider.overrideWithValue(FakeTokenStore(token)),
        repositoryProvider.overrideWithValue(repo),
      ],
      child: const TiblingoApp(),
    ),
  );
  return repo;
}

/// Advance time without waiting for infinite animations (bouncing START bubble).
Future<void> settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
