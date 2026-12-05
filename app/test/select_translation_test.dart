import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/features/lesson/exercise_views.dart';
import 'package:tiblingo/widgets/character_image.dart';

const _exercise = Exercise(
  id: 6,
  type: 'select_translation',
  prompt: 'Select the correct translation',
  payload: {
    'english': 'boy',
    'options': [
      {'tibetan': 'བུ་', 'word': 'bu'},
      {'tibetan': 'དཔེ་དེབ་', 'word': 'dpe_deb'},
      {'tibetan': 'སེམས་ཅན་', 'word': 'sems_can'},
    ],
    'answer': 'བུ་',
  },
);

void main() {
  testWidgets('select_translation: host says the word, learner picks Tibetan', (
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

    expect(find.text('Select the correct translation'), findsOneWidget);
    expect(find.text('boy'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is CharacterImage && w.characterKey == 'host1',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('option-དཔེ་དེབ་')));
    await tester.pump();
    expect(answer == expectedAnswer(_exercise), isFalse);

    await tester.tap(find.byKey(const Key('option-བུ་')));
    await tester.pump();
    expect(answer, expectedAnswer(_exercise));
    expect(_exercise.solutionIsTibetan, isTrue);
  });
}
