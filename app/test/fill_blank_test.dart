import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/features/lesson/exercise_views.dart';
import 'package:tiblingo/widgets/character_image.dart';

const _exercise = Exercise(
  id: 7,
  type: 'fill_blank',
  prompt: 'Fill in the blank',
  payload: {
    'before': 'སྒྲོལ་མ་བུད་མེད་',
    'after': '',
    'options': [
      {'tibetan': 'ཡིན་', 'word': 'yin'},
      {'tibetan': 'འདུག་', 'word': 'dug'},
      {'tibetan': 'རེད་', 'word': 'red'},
    ],
    'answer': 'རེད་',
    'sentence': 'སྒྲོལ་མ་བུད་མེད་རེད་',
  },
);

String _bubble(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const Key('blank-sentence')))
    .textSpan!
    .toPlainText(includePlaceholders: false);

void main() {
  Future<void> open(
    WidgetTester tester, {
    bool? correct,
    bool locked = false,
    AnswerChanged? onChanged,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExerciseView(
            exercise: _exercise,
            characterKey: 'host1',
            locked: locked,
            correct: correct,
            onChanged: onChanged ?? (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('fill_blank: the picked word fills the gap', (tester) async {
    String? answer;
    await open(tester, onChanged: (a) => answer = a);

    expect(find.text('Fill in the blank'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is CharacterImage && w.characterKey == 'host1',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('blank-gap')), findsOneWidget);
    expect(_bubble(tester), 'སྒྲོལ་མ་བུད་མེད་');

    await tester.tap(find.byKey(const Key('option-ཡིན་')));
    await tester.pump();
    expect(answer == expectedAnswer(_exercise), isFalse);
    expect(_bubble(tester), 'སྒྲོལ་མ་བུད་མེད་ཡིན་');
    expect(find.byKey(const Key('blank-gap')), findsNothing);

    await tester.tap(find.byKey(const Key('option-རེད་')));
    await tester.pump();
    expect(answer, expectedAnswer(_exercise));
    expect(_bubble(tester), 'སྒྲོལ་མ་བུད་མེད་རེད་');
  });

  test('a wrong answer shows the whole sentence in Tibetan', () {
    expect(_exercise.solutionText, 'སྒྲོལ་མ་བུད་མེད་རེད་');
    expect(_exercise.solutionIsTibetan, isTrue);
  });
}
