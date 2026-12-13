import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/widgets/duo_button.dart';

import 'fakes.dart';

const _payload = {
  'english': [
    {'text': 'boy', 'word': 'bu'},
    {'text': 'apple', 'word': 'ku_shu'},
    {'text': 'girl', 'word': 'bu_mo'},
    {'text': 'book', 'word': 'dpe_deb'},
  ],
  'tibetan': [
    {'text': 'དཔེ་དེབ་', 'word': 'dpe_deb'},
    {'text': 'བུ་མོ་', 'word': 'bu_mo'},
    {'text': 'ཀུ་ཤུ་', 'word': 'ku_shu'},
    {'text': 'བུ་', 'word': 'bu'},
  ],
  'answer': ['bu', 'ku_shu', 'bu_mo', 'dpe_deb'],
};

/// English row → Tibetan row of its pair in [_payload].
const _pairs = {0: 3, 1: 2, 2: 1, 3: 0};

Finder _en(int i) => find.byKey(Key('match-en-$i'));
Finder _bo(int i) => find.byKey(Key('match-bo-$i'));

Future<void> _pair(WidgetTester tester, int en, int bo) async {
  await tester.tap(_en(en));
  await tester.pump();
  await tester.tap(_bo(bo));
  await tester.pump(const Duration(milliseconds: 500));
}

Future<FakeRepo> _start(
  WidgetTester tester, {
  String type = 'match',
  List<Map<String, dynamic>> after = const [],
}) async {
  final repo = await pumpApp(tester, token: 'saved');
  repo.lessonDetail = LessonDetail.fromJson({
    'id': 1,
    'kind': 'lesson',
    'title': 'Lesson 1',
    'xp_reward': 10,
    'unit_title': 'Form basic sentences',
    'character_key': 'host1',
    'exercises': [
      {
        'id': 41,
        'type': type,
        'prompt': 'Tap the matching pairs',
        'payload': _payload,
      },
      ...after,
    ],
  });
  await settle(tester, 20);
  await tester.tap(find.byKey(const Key('node-1')));
  await settle(tester, 4);
  await tester.tap(find.byKey(const Key('popover-start')));
  await settle(tester, 10);
  return repo;
}

void main() {
  testWidgets('match: no Check; the lesson moves on once all pairs match', (
    tester,
  ) async {
    final repo = await _start(tester);
    expect(find.text('Tap the matching pairs'), findsOneWidget);
    expect(find.byKey(const Key('check')), findsNothing);
    expect(find.text('boy'), findsOneWidget);
    expect(find.text('བུ་'), findsOneWidget);

    for (final MapEntry(key: en, value: bo) in _pairs.entries) {
      await _pair(tester, en, bo);
    }
    await settle(tester, 10);

    expect(repo.completed!.correct, 1);
    expect(repo.completed!.total, 1);
    expect(repo.completed!.mistakes, isEmpty);
    expect(find.text('Lesson complete!'), findsOneWidget);
  });

  testWidgets('match: a wrong pair costs no heart, but is not first try', (
    tester,
  ) async {
    final repo = await _start(tester);
    expect(find.text('5'), findsOneWidget); // hearts

    await _pair(tester, 0, 0); // boy ≠ book
    expect(find.text('5'), findsOneWidget);
    // Both reset: the pair can still be matched.
    for (final MapEntry(key: en, value: bo) in _pairs.entries) {
      await _pair(tester, en, bo);
    }
    await settle(tester, 10);

    expect(repo.completed!.correct, 0);
    expect(repo.completed!.total, 1);
    expect(find.text('Lesson complete!'), findsOneWidget);
  });

  testWidgets('listen_match: audio tiles on the left, English on the right', (
    tester,
  ) async {
    final repo = await _start(tester, type: 'listen_match');
    expect(find.text('Tap the matching pairs'), findsOneWidget);
    // Tibetan is heard, not shown.
    expect(find.text('བུ་'), findsNothing);
    expect(find.byKey(const Key('audio-label')), findsNWidgets(4));
    expect(find.text('boy'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      expect(
        tester.getCenter(_bo(i)).dx,
        lessThan(tester.getCenter(_en(i)).dx),
      );
    }
    // A listening page: Check stays greyed out, "Can't listen now" offered.
    final check = tester.widget<DuoButton>(
      find.byKey(const Key('check')),
    );
    expect(check.onPressed, isNull);
    expect(find.byKey(const Key('cant-listen')), findsOneWidget);

    for (final MapEntry(key: en, value: bo) in _pairs.entries) {
      await _pair(tester, en, bo);
    }
    await settle(tester, 10);

    expect(repo.completed!.correct, 1);
    expect(find.text('Lesson complete!'), findsOneWidget);
  });

  testWidgets("listen_match: can't listen now skips it", (tester) async {
    await _start(
      tester,
      type: 'listen_match',
      after: [
        {
          'id': 42,
          'type': 'select_translation',
          'prompt': 'Select the correct translation',
          'payload': {
            'english': 'boy',
            'options': [
              {'tibetan': 'བུ་', 'word': 'bu'},
              {'tibetan': 'དཔེ་དེབ་', 'word': 'dpe_deb'},
            ],
            'answer': 'བུ་',
          },
        },
      ],
    );
    await tester.tap(find.byKey(const Key('cant-listen')));
    await settle(tester, 3);
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 3);
    expect(find.text('Tap the matching pairs'), findsNothing);
    expect(find.text('Select the correct translation'), findsOneWidget);
  });
}
