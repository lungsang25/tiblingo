import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/core/characters.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/widgets/character_image.dart';

import 'fakes.dart';

const _letterMatch = {
  'type': 'letter_match',
  'prompt': 'Tap the matching pairs',
  'payload': {
    'english': [
      {'text': 'ku', 'word': 'ku'},
      {'text': 'ga', 'word': 'ga'},
      {'text': 'ba', 'word': 'ba'},
      {'text': 'nga', 'word': 'nga'},
      {'text': 'da', 'word': 'da'},
    ],
    'tibetan': [
      {'text': 'ག་', 'word': 'ga', 'audio': 'letters/ga'},
      {'text': 'ང་', 'word': 'nga', 'audio': 'words/nga'},
      {'text': 'ད་', 'word': 'da', 'audio': 'letters/da'},
      {'text': 'ཀུ་', 'word': 'ku', 'audio': 'letters/ku'},
      {'text': 'བ་', 'word': 'ba', 'audio': 'letters/ba'},
    ],
    'answer': ['ku', 'ga', 'ba', 'nga', 'da'],
  },
};

const _listenSelect = {
  'type': 'listen_select',
  'prompt': 'What do you hear?',
  'payload': {
    'audio': 'letters/re',
    'options': [
      {'label': 'ra', 'audio': 'letters/ra'},
      {'label': 're', 'audio': 'letters/re'},
      {'label': 'mo', 'audio': 'words/mo'},
      {'label': 'ku', 'audio': 'letters/ku'},
    ],
    'answer': 're',
    'cheer_after': 'Nice! Ready for a challenge?',
    'cheer_pose': 'lift',
  },
};

/// Wylie row → Tibetan row of its pair in [_letterMatch].
const _pairs = {0: 3, 1: 0, 2: 4, 3: 1, 4: 2};

Finder _wylie(int i) => find.byKey(Key('match-en-$i'));
Finder _bo(int i) => find.byKey(Key('match-bo-$i'));

Future<FakeRepo> _start(
  WidgetTester tester,
  List<Map<String, dynamic>> pages,
) async {
  final repo = await pumpApp(tester, token: 'saved');
  repo.lessonDetail = LessonDetail.fromJson({
    'id': 1,
    'kind': 'practice',
    'title': 'Practice',
    'xp_reward': 10,
    'unit_title': 'Form basic sentences',
    'character_key': 'host1',
    'exercises': [
      for (final (i, p) in pages.indexed) {'id': i + 1, ...p},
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
  testWidgets('letter_match: Tibetan left, Wylie right; ends when all match', (
    tester,
  ) async {
    final repo = await _start(tester, [_letterMatch]);
    expect(find.text('ཀུ་'), findsOneWidget);
    expect(find.text('ku'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      expect(
        tester.getCenter(_bo(i)).dx,
        lessThan(tester.getCenter(_wylie(i)).dx),
      );
    }
    // Can be done by reading: not a listening page, and no Check.
    expect(find.byKey(const Key('check')), findsNothing);
    expect(find.byKey(const Key('cant-listen')), findsNothing);

    for (final MapEntry(key: wylie, value: bo) in _pairs.entries) {
      expect(find.text('Lesson complete!'), findsNothing);
      await tester.tap(_bo(bo));
      await tester.pump();
      await tester.tap(_wylie(wylie));
      await tester.pump(const Duration(milliseconds: 500));
    }
    await settle(tester, 10);
    expect(repo.completed!.correct, 1);
    expect(find.text('Lesson complete!'), findsOneWidget);
  });

  testWidgets('listen_select: pick a sound, check, then the barbell yak', (
    tester,
  ) async {
    final repo = await _start(tester, [_listenSelect]);
    expect(find.text('What do you hear?'), findsOneWidget);
    expect(find.byKey(const Key('play-audio')), findsOneWidget);

    await tester.tap(find.byKey(const Key('option-re')));
    await settle(tester, 3);
    await tester.tap(find.byKey(const Key('check')));
    await settle(tester, 3);
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 3);

    expect(find.text('Nice! Ready for a challenge?'), findsOneWidget);
    final yak = tester.widget<CharacterImage>(find.byType(CharacterImage));
    expect((yak.characterKey, yak.pose), ('mascot', Pose.lift));

    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 10);
    expect(repo.completed!.correct, 1);
  });

  testWidgets('listen_select: a wrong pick shows the right Wylie', (
    tester,
  ) async {
    await _start(tester, [_listenSelect]);
    await tester.tap(find.byKey(const Key('option-ra')));
    await settle(tester, 3);
    await tester.tap(find.byKey(const Key('check')));
    await settle(tester, 3);
    expect(find.text('Correct answer:'), findsOneWidget);
    expect(find.text('re'), findsNWidgets(2)); // its box and the banner
  });

  testWidgets("listen_select: can't listen now skips it", (tester) async {
    await _start(tester, [_listenSelect, _letterMatch]);
    await tester.tap(find.byKey(const Key('cant-listen')));
    await settle(tester, 3);
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 3);
    expect(find.text('What do you hear?'), findsNothing);
    // The yak still invites the learner on, then the next page comes.
    expect(find.text('Nice! Ready for a challenge?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 3);
    expect(find.text('Tap the matching pairs'), findsOneWidget);
  });
}
