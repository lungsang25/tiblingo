import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/core/characters.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/widgets/character_image.dart';

import 'fakes.dart';

Map<String, dynamic> _meaning(
  int id,
  String bo,
  String answer, {
  bool checkpoint = false,
}) => {
  'id': id,
  'type': 'select_meaning',
  'prompt': 'What does this mean?',
  'payload': {
    'tibetan': bo,
    'wylie': '',
    'options': ['I', 'you', 'he'],
    'answer': answer,
    if (checkpoint) 'fix_mistakes_after': true,
  },
};

Future<void> _answer(WidgetTester tester, String option) async {
  await tester.tap(find.byKey(Key('option-$option')));
  await tester.pump();
  await tester.tap(find.byKey(const Key('check')));
  await settle(tester, 3);
  await tester.tap(find.byKey(const Key('continue')));
  await settle(tester, 3);
}

Finder get _intro => find.byKey(const Key('fix-mistakes'));
Finder get _label => find.text('PREVIOUS MISTAKE');

String _bo(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data)
    .firstWhere((d) => d == 'ང' || d == 'ཁྱེད་རང' || d == 'ཁོ')!;

void main() {
  testWidgets(
    'missed pages come back after the fix_mistakes_after checkpoint',
    (tester) async {
      final repo = await pumpApp(tester, token: 'saved');
      repo.lessonDetail = LessonDetail.fromJson({
        'id': 1,
        'kind': 'lesson',
        'title': 'Lesson 1',
        'xp_reward': 10,
        'unit_title': 'Form basic sentences',
        'character_key': 'host1',
        'exercises': [
          _meaning(31, 'ང', 'I'),
          _meaning(32, 'ཁྱེད་རང', 'you', checkpoint: true),
          _meaning(33, 'ཁོ', 'he'),
        ],
      });
      await settle(tester, 20);
      await tester.tap(find.byKey(const Key('node-1')));
      await settle(tester, 4);
      await tester.tap(find.byKey(const Key('popover-start')));
      await settle(tester, 10);

      expect(find.text('5'), findsOneWidget); // hearts
      await _answer(tester, 'he'); // miss page 1: costs a heart
      expect(find.text('4'), findsOneWidget);
      expect(_intro, findsNothing);
      expect(_bo(tester), 'ཁྱེད་རང');
      expect(_label, findsNothing);
      await _answer(tester, 'you'); // checkpoint page

      // The fix-mistakes screen, then page 1 again, before page 3.
      expect(_intro, findsOneWidget);
      expect(
        find.text("Let's fix some mistakes. No hearts needed!"),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('continue')));
      await settle(tester, 3);
      expect(_intro, findsNothing);
      expect(_bo(tester), 'ང');
      expect(_label, findsOneWidget);

      // Missing it again costs no heart and asks it once more, no intro.
      await _answer(tester, 'you');
      expect(find.text('4'), findsOneWidget);
      expect(_intro, findsNothing);
      expect(_bo(tester), 'ང');
      expect(_label, findsOneWidget);
      await _answer(tester, 'I');

      // Then the rest of the lesson.
      expect(_intro, findsNothing);
      expect(_bo(tester), 'ཁོ');
      expect(_label, findsNothing);
      await _answer(tester, 'he');
      await settle(tester, 10);

      expect(repo.completed!.correct, 2);
      expect(repo.completed!.total, 3);
      expect(repo.completed!.mistakes, [31]);
      expect(find.text('Lesson complete!'), findsOneWidget);
    },
  );

  testWidgets("the checkpoint still counts when its listening page is skipped", (
    tester,
  ) async {
    final repo = await pumpApp(tester, token: 'saved');
    repo.lessonDetail = LessonDetail.fromJson({
      'id': 1,
      'kind': 'lesson',
      'title': 'Lesson 1',
      'xp_reward': 10,
      'unit_title': 'Form basic sentences',
      'character_key': 'host1',
      'exercises': [
        _meaning(31, 'ང', 'I'),
        {
          'id': 32,
          'type': 'listen_tap',
          'prompt': 'Tap what you hear',
          'payload': {
            'audio': 'ku_shu_gcig',
            'english': 'one apple',
            'tokens': [
              {'text': 'གཅིག་', 'word': 'gcig'},
              {'text': 'ཀུ་ཤུ་', 'word': 'ku_shu'},
            ],
            'answer': ['ཀུ་ཤུ་', 'གཅིག་'],
            'fix_mistakes_after': true,
          },
        },
        _meaning(33, 'ཁོ', 'he'),
      ],
    });
    await settle(tester, 20);
    await tester.tap(find.byKey(const Key('node-1')));
    await settle(tester, 4);
    await tester.tap(find.byKey(const Key('popover-start')));
    await settle(tester, 10);

    await _answer(tester, 'he'); // miss page 1
    expect(find.text('Tap what you hear'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cant-listen')));
    await settle(tester, 3);
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 3);

    // Fix mistakes before page 3, even though the checkpoint page was skipped.
    expect(_intro, findsOneWidget);
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 3);
    expect(_bo(tester), 'ང');
    expect(_label, findsOneWidget);
    await _answer(tester, 'I');
    expect(_bo(tester), 'ཁོ');
    expect(_label, findsNothing);
  });

  testWidgets('no mistakes: no fix-mistakes screen at the checkpoint', (
    tester,
  ) async {
    final repo = await pumpApp(tester, token: 'saved');
    repo.lessonDetail = LessonDetail.fromJson({
      'id': 1,
      'kind': 'lesson',
      'title': 'Lesson 1',
      'xp_reward': 10,
      'unit_title': 'Form basic sentences',
      'character_key': 'host1',
      'exercises': [
        _meaning(31, 'ང', 'I', checkpoint: true),
        _meaning(33, 'ཁོ', 'he'),
      ],
    });
    await settle(tester, 20);
    await tester.tap(find.byKey(const Key('node-1')));
    await settle(tester, 4);
    await tester.tap(find.byKey(const Key('popover-start')));
    await settle(tester, 10);

    await _answer(tester, 'I');
    expect(_intro, findsNothing);
    expect(_bo(tester), 'ཁོ');
  });

  group('claim XP stats', () {
    Future<FakeRepo> start(
      WidgetTester tester,
      List<Map<String, dynamic>> exercises,
    ) async {
      final repo = await pumpApp(tester, token: 'saved');
      repo.lessonDetail = LessonDetail.fromJson({
        'id': 1,
        'kind': 'lesson',
        'title': 'Lesson 1',
        'xp_reward': 10,
        'unit_title': 'Form basic sentences',
        'character_key': 'host1',
        'exercises': exercises,
      });
      await settle(tester, 20);
      await tester.tap(find.byKey(const Key('node-1')));
      await settle(tester, 4);
      await tester.tap(find.byKey(const Key('popover-start')));
      await settle(tester, 10);
      return repo;
    }

    Map<String, dynamic> listen(int id) => {
      'id': id,
      'type': 'listen_tap',
      'prompt': 'Tap what you hear',
      'payload': {
        'audio': 'ku_shu_gcig',
        'english': 'an apple',
        'tokens': [
          {'text': 'གཅིག་', 'word': 'gcig'},
          {'text': 'ཀུ་ཤུ་', 'word': 'ku_shu'},
        ],
        'answer': ['ཀུ་ཤུ་', 'གཅིག་'],
      },
    };

    Future<void> skipListening(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('cant-listen')));
      await settle(tester, 3);
      await tester.tap(find.byKey(const Key('continue')));
      await settle(tester, 10);
    }

    testWidgets('skipping listening does not erase a missed page', (
      tester,
    ) async {
      final repo = await start(tester, [
        _meaning(31, 'ང', 'I'),
        listen(32),
        listen(34),
        _meaning(33, 'ཁོ', 'he'),
      ]);
      await _answer(tester, 'I');
      await tester.tap(find.byKey(const Key('token-0'))); // wrong order
      await tester.pump();
      await tester.tap(find.byKey(const Key('token-1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('check')));
      await settle(tester, 3);
      await tester.tap(find.byKey(const Key('continue')));
      await settle(tester, 3);

      await skipListening(tester); // page 34, never answered: not scored
      await _answer(tester, 'he');
      await settle(tester, 10);
      expect(repo.completed!.correct, 2);
      expect(repo.completed!.total, 3); // 31, 32 (missed), 33
      expect(repo.completed!.mistakes, [32]);
    });

    testWidgets('skipping a last listening page keeps a perfect score', (
      tester,
    ) async {
      final repo = await start(tester, [
        _meaning(31, 'ང', 'I'),
        _meaning(33, 'ཁོ', 'he'),
        listen(32),
      ]);
      await _answer(tester, 'I');
      await _answer(tester, 'he');
      await skipListening(tester);
      expect(repo.completed!.correct, 2);
      expect(repo.completed!.total, 2);
      expect(find.text('100%'), findsOneWidget);
    });

    Future<int> playWithPause(WidgetTester tester, {required bool away}) async {
      final repo = await start(tester, [_meaning(31, 'ང', 'I')]);
      void set(AppLifecycleState s) =>
          tester.binding.handleAppLifecycleStateChanged(s);
      if (away) {
        set(AppLifecycleState.inactive);
        set(AppLifecycleState.hidden);
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 2)),
      );
      if (away) {
        set(AppLifecycleState.inactive);
        set(AppLifecycleState.resumed);
      }
      await _answer(tester, 'I');
      await settle(tester, 10);
      return repo.completedDurationSec!;
    }

    testWidgets('time on the page counts', (tester) async {
      expect(await playWithPause(tester, away: false), greaterThanOrEqualTo(2));
    });

    testWidgets('time away from the app does not count', (tester) async {
      expect(await playWithPause(tester, away: true), lessThan(2));
    });

    Map<String, dynamic> hard(Map<String, dynamic> e) => {
      ...e,
      'payload': {...e['payload'] as Map, 'hard': true},
    };

    final perfectYak = find.byWidgetPredicate(
      (w) => w is CharacterImage && w.pose == Pose.perfect,
    );

    testWidgets('all hard exercises right: Perfect! with the yak', (
      tester,
    ) async {
      await start(tester, [
        _meaning(31, 'ང', 'I'),
        hard(_meaning(33, 'ཁོ', 'he')),
      ]);
      await _answer(tester, 'I');
      await _answer(tester, 'he');
      await settle(tester, 10);
      expect(find.text('Perfect!'), findsOneWidget);
      expect(find.text('You make this look easy'), findsOneWidget);
      expect(perfectYak, findsOneWidget);
      expect(find.text('Lesson complete!'), findsNothing);
    });

    testWidgets('a miss on an easier page still earns Perfect!', (
      tester,
    ) async {
      await start(tester, [
        _meaning(31, 'ང', 'I'),
        hard(_meaning(33, 'ཁོ', 'he')),
      ]);
      await _answer(tester, 'he'); // miss the easier page
      await _answer(tester, 'he');
      await tester.tap(find.byKey(const Key('continue')));
      await settle(tester, 3);
      await _answer(tester, 'I');
      await settle(tester, 10);
      expect(find.text('Perfect!'), findsOneWidget);
    });

    testWidgets('a hard exercise fixed after a miss is not Perfect!', (
      tester,
    ) async {
      await start(tester, [hard(_meaning(33, 'ཁོ', 'he'))]);
      await _answer(tester, 'I'); // miss it
      await tester.tap(find.byKey(const Key('continue')));
      await settle(tester, 3);
      await _answer(tester, 'he');
      await settle(tester, 10);
      expect(find.text('Lesson complete!'), findsOneWidget);
      expect(find.text('Perfect!'), findsNothing);
      expect(perfectYak, findsNothing);
    });

    testWidgets('a lesson with no hard exercises is not Perfect!', (
      tester,
    ) async {
      await start(tester, [_meaning(31, 'ང', 'I')]);
      await _answer(tester, 'I');
      await settle(tester, 10);
      expect(find.text('Lesson complete!'), findsOneWidget);
      expect(find.text('Perfect!'), findsNothing);
    });
  });

  group('cheer page', () {
    const text = "You're ready for hard mode! Let's goooo!";
    final cheer = find.byKey(const Key('cheer'));

    Future<FakeRepo> start(
      WidgetTester tester,
      List<Map<String, dynamic>> exercises,
    ) async {
      final repo = await pumpApp(tester, token: 'saved');
      repo.lessonDetail = LessonDetail.fromJson({
        'id': 1,
        'kind': 'lesson',
        'title': 'Lesson 1',
        'xp_reward': 10,
        'unit_title': 'Form basic sentences',
        'character_key': 'host1',
        'exercises': exercises,
      });
      await settle(tester, 20);
      await tester.tap(find.byKey(const Key('node-1')));
      await settle(tester, 4);
      await tester.tap(find.byKey(const Key('popover-start')));
      await settle(tester, 10);
      return repo;
    }

    Map<String, dynamic> cheering(Map<String, dynamic> e) => {
      ...e,
      'payload': {...e['payload'] as Map, 'cheer_after': text},
    };

    testWidgets('follows the last page, then the lesson completes', (
      tester,
    ) async {
      final repo = await start(tester, [
        _meaning(31, 'ང', 'I'),
        cheering(_meaning(33, 'ཁོ', 'he')),
      ]);
      await _answer(tester, 'I');
      expect(cheer, findsNothing);
      await _answer(tester, 'he');

      expect(cheer, findsOneWidget);
      expect(find.text(text), findsOneWidget);
      expect(repo.completed, isNull);

      await tester.tap(find.byKey(const Key('continue')));
      await settle(tester, 10);
      expect(repo.completed!.total, 2);
      expect(find.text('Lesson complete!'), findsOneWidget);
    });

    testWidgets('waits until mistakes are fixed', (tester) async {
      await start(tester, [
        _meaning(31, 'ང', 'I'),
        cheering(_meaning(33, 'ཁོ', 'he')),
      ]);
      await _answer(tester, 'he'); // miss page 1
      await _answer(tester, 'he');
      expect(_intro, findsOneWidget);
      expect(cheer, findsNothing);

      await tester.tap(find.byKey(const Key('continue')));
      await settle(tester, 3);
      expect(cheer, findsNothing);
      await _answer(tester, 'I');
      expect(cheer, findsOneWidget);
    });

    testWidgets('still shows when its listening page is skipped', (
      tester,
    ) async {
      final repo = await start(tester, [
        _meaning(31, 'ང', 'I'),
        {
          'id': 32,
          'type': 'listen_tap',
          'prompt': 'Tap what you hear',
          'payload': {
            'audio': 'ku_shu_gcig',
            'english': 'an apple',
            'tokens': [
              {'text': 'གཅིག་', 'word': 'gcig'},
              {'text': 'ཀུ་ཤུ་', 'word': 'ku_shu'},
            ],
            'answer': ['ཀུ་ཤུ་', 'གཅིག་'],
            'cheer_after': text,
          },
        },
      ]);
      await _answer(tester, 'I');
      await tester.tap(find.byKey(const Key('cant-listen')));
      await settle(tester, 3);
      await tester.tap(find.byKey(const Key('continue')));
      await settle(tester, 3);
      expect(cheer, findsOneWidget);

      await tester.tap(find.byKey(const Key('continue')));
      await settle(tester, 10);
      expect(repo.completed, isNotNull);
    });

    testWidgets('cheer_before on the first page opens the session', (
      tester,
    ) async {
      final first = _meaning(31, 'ང', 'I');
      await start(tester, [
        {
          ...first,
          'payload': {
            ...first['payload'] as Map,
            'cheer_before': "Let's recap!",
            'cheer_pose': 'notes',
          },
        },
        _meaning(32, 'ཁྱེད་རང', 'you'),
      ]);

      expect(cheer, findsOneWidget);
      expect(find.text("Let's recap!"), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is CharacterImage && w.pose == Pose.notes,
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('check')), findsNothing);

      await tester.tap(find.byKey(const Key('continue')));
      await settle(tester, 3);
      expect(cheer, findsNothing);
      expect(_bo(tester), 'ང');
      await _answer(tester, 'I');
      expect(cheer, findsNothing); // shown once only
      expect(_bo(tester), 'ཁྱེད་རང');
    });
  });
}
