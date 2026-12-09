import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/features/lesson/exercise_views.dart';
import 'package:tiblingo/widgets/character_image.dart';

import 'fakes.dart';

const _exercise = Exercise(
  id: 2,
  type: 'listen_tap',
  prompt: 'Tap what you hear',
  payload: {
    'audio': 'dpe_deb_de',
    'english': 'that book',
    'tokens': [
      {'text': 'དཔེ་དེབ་', 'word': 'dpe_deb'},
      {'text': 'འདི་', 'word': 'di'},
      {'text': 'དེ་', 'word': 'de'},
      {'text': 'ཀུ་ཤུ་', 'word': 'ku_shu'},
    ],
    'answer': ['དཔེ་དེབ་', 'དེ་'],
  },
);

void main() {
  _meaning();
  newWordTests();
  testWidgets('listen_tap: tiles move up to the lines and back down', (
    tester,
  ) async {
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

    expect(find.text('Tap what you hear'), findsOneWidget);
    expect(find.byKey(const Key('play-sentence')), findsOneWidget);
    expect(find.text('SLOW'), findsOneWidget);
    // Spoken by the unit's host (no speaker override in the payload).
    expect(
      find.byWidgetPredicate(
        (w) => w is CharacterImage && w.characterKey == 'host1',
      ),
      findsOneWidget,
    );
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(Key('token-$i')), findsOneWidget);
    }

    // Tap "that", then "book": wrong order.
    await tester.tap(find.byKey(const Key('token-2')));
    await tester.tap(find.byKey(const Key('token-0')));
    await tester.pump();
    expect(find.byKey(const Key('token-2')), findsNothing); // now a ghost
    expect(answer, 'དེ་|དཔེ་དེབ་');
    expect(answer == expectedAnswer(_exercise), isFalse);

    // Tap a placed tile to send it back down, then re-add in order.
    await tester.tap(find.byKey(const Key('answer-2')));
    await tester.pump();
    expect(find.byKey(const Key('answer-2')), findsNothing);
    expect(find.byKey(const Key('token-2')), findsOneWidget);
    await tester.tap(find.byKey(const Key('token-2')));
    await tester.pump();
    expect(answer, expectedAnswer(_exercise));

    // Removing everything clears the answer (Check disabled).
    await tester.tap(find.byKey(const Key('answer-0')));
    await tester.tap(find.byKey(const Key('answer-2')));
    await tester.pump();
    expect(answer, isNull);
  });

  test('listen_tap solution is shown as Tibetan', () {
    expect(_exercise.solutionIsTibetan, isTrue);
    expect(_exercise.solutionText, 'དཔེ་དེབ་དེ་');
  });

  testWidgets("CAN'T LISTEN NOW asks to confirm, can be undone, then skips", (
    tester,
  ) async {
    final repo = await pumpApp(tester, token: 'saved');
    final base = fakeLesson();
    repo.lessonDetail = LessonDetail(
      id: base.id,
      kind: base.kind,
      title: base.title,
      xpReward: base.xpReward,
      unitTitle: base.unitTitle,
      characterKey: base.characterKey,
      exercises: [_exercise, ...base.exercises],
    );
    await settle(tester, 20);
    await tester.tap(find.byKey(const Key('node-1')));
    await settle(tester, 4);
    await tester.tap(find.byKey(const Key('popover-start')));
    await settle(tester, 10);

    expect(find.text('Tap what you hear'), findsOneWidget);
    await tester.tap(find.byKey(const Key('token-0')));
    await tester.pump();

    // Confirmation panel; the exercise stays on screen.
    await tester.tap(find.byKey(const Key('cant-listen')));
    await settle(tester, 3);
    expect(find.text("We'll skip listening for this lesson."), findsOneWidget);
    expect(find.text('Tap what you hear'), findsOneWidget);

    // UNDO goes back to the same exercise, picked tiles kept.
    await tester.tap(find.byKey(const Key('undo-skip')));
    await settle(tester, 3);
    expect(find.byKey(const Key('skip-panel')), findsNothing);
    expect(find.byKey(const Key('answer-0')), findsOneWidget);
    expect(find.byKey(const Key('check')), findsOneWidget);

    // Skip again and CONTINUE: moves on to the next exercise.
    await tester.tap(find.byKey(const Key('cant-listen')));
    await settle(tester, 3);
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 3);
    expect(find.text('Tap what you hear'), findsNothing);
    expect(find.text('What does this mean?'), findsOneWidget);
    expect(find.byKey(const Key('cant-listen')), findsNothing);
    expect(find.text('5'), findsOneWidget); // no heart lost
  });
}

void _meaning() {
  test('listen_tap meaning is its English translation', () {
    expect(_exercise.meaningText, 'that book');
  });
}

const _newWord = Exercise(
  id: 7,
  type: 'listen_tap',
  prompt: 'Tap what you hear',
  payload: {
    'audio': 'bu_mo_zhig',
    'english': 'a girl',
    'tokens': [
      {'text': 'བུ་', 'word': 'bu'},
      {'text': 'བུ་མོ་', 'word': 'bu_mo'},
      {'text': 'ཞིག་', 'word': 'zhig'},
    ],
    'answer': ['བུ་མོ་', 'ཞིག་'],
    'new_word': true,
    'tap_hint_token': 2,
    'tap_hint_meaning': 'a',
  },
);

Future<void> _openNewWord(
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
          exercise: _newWord,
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

void newWordTests() {
  testWidgets('new word tile: spotlight shows its meaning, not placed', (
    tester,
  ) async {
    String? answer;
    await _openNewWord(tester, onChanged: (a) => answer = a);
    expect(find.byKey(const Key('new-word-badge')), findsOneWidget);
    expect(find.byKey(const Key('tap-hint-word')), findsOneWidget);

    await tester.tap(find.byKey(const Key('tap-hint-word')));
    await tester.pump();
    expect(find.byKey(const Key('tap-hint-word')), findsNothing);
    expect(find.byKey(const Key('hint-list')), findsOneWidget);
    expect(find.text('a'), findsOneWidget);
    expect(answer, isNull);
    expect(find.byKey(const Key('token-2')), findsOneWidget);

    // Building the answer works as usual and closes the meaning.
    await tester.tap(find.byKey(const Key('token-1')));
    await tester.pump();
    expect(find.byKey(const Key('hint-list')), findsNothing);
    await tester.tap(find.byKey(const Key('token-2')));
    await tester.pump();
    expect(answer, expectedAnswer(_newWord));
  });

  testWidgets('new word spotlight not shown when re-asked', (tester) async {
    await _openNewWord(tester, retry: true);
    expect(find.byKey(const Key('tap-hint-word')), findsNothing);
    expect(find.byKey(const Key('new-word-badge')), findsNothing);
  });
}
