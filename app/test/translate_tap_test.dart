import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/core/characters.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/features/lesson/exercise_views.dart';
import 'package:tiblingo/widgets/character_image.dart';

const _exercise = Exercise(
  id: 3,
  type: 'translate_tap',
  prompt: 'Translate this sentence',
  payload: {
    'audio': 'bu_di',
    'words': [
      {
        'text': 'བུ་',
        'word': 'bu',
        'hints': ['boy', 'a boy', 'the boy'],
      },
      {
        'text': 'འདི་',
        'word': 'di',
        'hints': ['this', 'she', 'her'],
      },
    ],
    'tokens': ['Tashi', 'This', 'boy'],
    'answer': ['This', 'boy'],
  },
);

void main() {
  testWidgets('translate_tap: hints on tap, build the answer', (tester) async {
    String? answer;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExerciseView(
            exercise: _exercise,
            characterKey: 'host1',
            locked: false,
            onChanged: (a) => answer = a,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Translate this sentence'), findsOneWidget);

    await tester.tap(find.byKey(const Key('hint-word-0')));
    await tester.pump();
    expect(find.text('a boy'), findsOneWidget);
    await tester.tap(find.byKey(const Key('hint-word-1')));
    await tester.pump();
    expect(find.text('she'), findsOneWidget);
    expect(find.text('a boy'), findsNothing);

    await tester.tap(find.byKey(const Key('token-1')));
    await tester.tap(find.byKey(const Key('token-2')));
    await tester.pump();
    expect(answer, 'This|boy');
  });

  group('hard exercise (English to Tibetan)', () {
    const hard = Exercise(
      id: 5,
      type: 'translate_to_bo',
      prompt: 'Translate this sentence',
      payload: {
        'hard': true,
        'hard_index': 1,
        'hard_total': 3,
        'speaker': 'mascot',
        'pose': 'crossed',
        'words': [
          {
            'text': 'A',
            'hints': ['གཅིག་'],
          },
          {
            'text': 'boy',
            'hints': ['བུ་'],
          },
          {
            'text': 'and',
            'hints': ['དང་'],
          },
          {
            'text': 'a',
            'hints': ['གཅིག་'],
          },
          {
            'text': 'girl',
            'hints': ['བུ་མོ་'],
          },
        ],
        'tokens': [
          {'text': 'བུ་', 'word': 'bu'},
          {'text': 'གཅིག་', 'word': 'gcig'},
          {'text': 'གཅིག་', 'word': 'gcig'},
          {'text': 'དང་', 'word': 'dang'},
          {'text': 'བུ་མོ་', 'word': 'bu_mo'},
          {'text': 'གཉིས་', 'word': 'gnyis'},
        ],
        'answer': ['བུ་', 'གཅིག་', 'དང་', 'བུ་མོ་', 'གཅིག་'],
      },
    );

    Future<void> open(
      WidgetTester tester, {
      bool retry = false,
      AnswerChanged? onChanged,
    }) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseView(
              exercise: hard,
              characterKey: 'host1',
              locked: false,
              previousMistake: retry,
              onChanged: onChanged ?? (_) {},
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('shows the tag and yak, with Tibetan hints and tiles', (
      tester,
    ) async {
      String? answer;
      await open(tester, onChanged: (a) => answer = a);
      expect(find.byKey(const Key('hard-badge')), findsOneWidget);
      expect(find.text('HARD EXERCISE (1/3)'), findsOneWidget);
      expect(find.byKey(const Key('play-sentence')), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is CharacterImage &&
              w.characterKey == 'mascot' &&
              w.pose == Pose.crossed,
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('hint-word-4')));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const Key('hint-list')),
          matching: find.text('བུ་མོ་'),
        ),
        findsOneWidget,
      );

      for (final i in [0, 2, 3, 4, 1]) {
        await tester.tap(find.byKey(Key('token-$i')));
        await tester.pump();
      }
      expect(answer, expectedAnswer(hard));
      expect(hard.solutionIsTibetan, isTrue);
    });

    testWidgets('re-asked page drops the tag', (tester) async {
      await open(tester, retry: true);
      expect(find.byKey(const Key('hard-badge')), findsNothing);
      expect(find.byKey(const Key('previous-mistake')), findsOneWidget);
    });
  });

  group('tap-on-a-word spotlight', () {
    const spotlit = Exercise(
      id: 4,
      type: 'translate_tap',
      prompt: 'Translate this sentence',
      payload: {
        'audio': 'dpe_deb_dang_ku_shu',
        'new_word': true,
        'tap_hint_word': 1,
        'words': [
          {
            'text': 'དཔེ་དེབ་',
            'word': 'dpe_deb',
            'hints': ['book'],
          },
          {
            'text': 'དང་',
            'word': 'dang',
            'hints': ['and', 'with'],
          },
          {
            'text': 'ཀུ་ཤུ་',
            'word': 'ku_shu',
            'hints': ['apple'],
          },
        ],
        'tokens': ['and', 'apple', 'Book', 'boy'],
        'answer': ['Book', 'and', 'apple'],
      },
    );

    Future<void> open(WidgetTester tester, {bool retry = false}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseView(
              exercise: spotlit,
              characterKey: 'host1',
              locked: false,
              previousMistake: retry,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('shows on open; tapping the word opens its hints', (
      tester,
    ) async {
      await open(tester);
      expect(find.byKey(const Key('new-word-badge')), findsOneWidget);
      expect(find.byKey(const Key('tap-hint-word')), findsOneWidget);

      await tester.tap(find.byKey(const Key('tap-hint-word')));
      await tester.pump();
      expect(find.byKey(const Key('tap-hint-word')), findsNothing);
      expect(find.text('with'), findsOneWidget);
    });

    testWidgets('tapping elsewhere just dismisses it', (tester) async {
      await open(tester);
      await tester.tapAt(const Offset(5, 5));
      await tester.pump();
      expect(find.byKey(const Key('tap-hint-word')), findsNothing);
      expect(find.text('with'), findsNothing);
    });

    testWidgets('not shown when the page is re-asked', (tester) async {
      await open(tester, retry: true);
      expect(find.byKey(const Key('tap-hint-word')), findsNothing);
      expect(find.byKey(const Key('previous-mistake')), findsOneWidget);
      expect(find.byKey(const Key('new-word-badge')), findsNothing);
    });
  });
}
