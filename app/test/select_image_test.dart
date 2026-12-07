import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/features/lesson/exercise_views.dart';

const _exercise = Exercise(
  id: 1,
  type: 'select_image',
  prompt: 'Select the correct image',
  payload: {
    'tibetan': 'དཔེ་དེབ་',
    'wylie': 'dpe deb',
    'english': 'book',
    'new_word': true,
    'word': 'dpe_deb',
    'audio': 'dpe_deb',
    'options': [
      {'word': 'ku_shu', 'label': 'Apple', 'image': 'apple'},
      {'word': 'dpe_deb', 'label': 'Book', 'image': 'book'},
      {'word': 'bud_med', 'label': 'Woman', 'image': 'woman'},
      {'word': 'skyes_pa', 'label': 'Man', 'image': 'man'},
    ],
    'answer': 'Book',
  },
);

void main() {
  testWidgets('select_image: hint toggles and picking an image reports it', (
    tester,
  ) async {
    String? answer;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExerciseView(
            exercise: _exercise,
            characterKey: 'mascot',
            locked: false,
            onChanged: (a) => answer = a,
          ),
        ),
      ),
    );

    expect(find.text('Select the correct image'), findsOneWidget);
    expect(find.text('NEW WORD'), findsOneWidget);
    expect(find.text('དཔེ་དེབ་'), findsOneWidget);
    expect(find.byKey(const Key('play-audio')), findsOneWidget);
    for (final label in ['Apple', 'Book', 'Woman', 'Man']) {
      expect(find.text(label), findsOneWidget);
    }

    // Translation is hidden until the word is tapped.
    expect(find.byKey(const Key('hint-translation')), findsNothing);
    final bookBefore = tester.getTopLeft(find.byKey(const Key('option-Book')));
    await tester.tap(find.byKey(const Key('hint-word')));
    await tester.pumpAndSettle();
    expect(find.text('book'), findsOneWidget);
    // The hint floats over the pictures; it must not push them down.
    expect(tester.getTopLeft(find.byKey(const Key('option-Book'))), bookBefore);
    await tester.tap(find.byKey(const Key('hint-word')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hint-translation')), findsNothing);

    // Tapping elsewhere (e.g. a picture) closes the hint.
    await tester.tap(find.byKey(const Key('hint-word')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('option-Book')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hint-translation')), findsNothing);
    expect(answer, 'Book');
    expect(answer, expectedAnswer(_exercise));
  });

  testWidgets('select_image: the pictures fit the page, nothing scrolls', (
    tester,
  ) async {
    // Phone-sized and laptop-browser-sized spaces for the exercise.
    for (final size in const [Size(390, 640), Size(520, 700), Size(760, 900)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExerciseView(
              key: ValueKey(size),
              exercise: _exercise,
              characterKey: 'mascot',
              locked: false,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();
      for (final s in tester.stateList<ScrollableState>(
        find.byType(Scrollable),
      )) {
        expect(s.position.maxScrollExtent, 0, reason: 'scrolls at $size');
      }
      final last = tester.getBottomLeft(find.byKey(const Key('option-Man')));
      expect(last.dy, lessThanOrEqualTo(size.height - 16), reason: '$size');
      // Tiles keep their shape when there's room (0.8 of their width).
      final tile = tester.getSize(find.byKey(const Key('option-Book')));
      expect(tile.height, lessThanOrEqualTo(tile.width / 0.8 + 0.5));
    }
    await tester.binding.setSurfaceSize(null);
  });
}
