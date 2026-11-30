import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/data/models.dart';

import 'fakes.dart';

Future<void> _openJumpTest(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('node-4')));
  await settle(tester, 6);
  await tester.tap(find.byKey(const Key('jump-start')));
  await settle(tester, 10);
}

Future<void> _answer(WidgetTester tester, String option) async {
  await tester.tap(find.byKey(Key('option-$option')));
  await tester.pump();
  await tester.tap(find.byKey(const Key('check')));
  await settle(tester, 3);
  await tester.tap(find.byKey(const Key('continue')));
  await settle(tester, 10);
}

void main() {
  testWidgets('later units offer JUMP HERE?; Not now goes back to the path', (
    tester,
  ) async {
    await pumpApp(tester, token: 'saved');
    await settle(tester, 20);
    expect(find.text('START'), findsOneWidget);
    // Every later unit's first node offers the jump (Units 2 and 3), and so
    // does the locked Section 2 card.
    expect(find.text('JUMP HERE?'), findsNWidgets(3));

    await tester.tap(find.byKey(const Key('node-4')));
    await settle(tester, 6);
    expect(
      find.text('Jump ahead to Unit 2 and increase your Tiblingo Score!'),
      findsOneWidget,
    );
    expect(find.text('UNIT 2'), findsOneWidget);
    expect(find.text('START TEST'), findsOneWidget);

    await tester.tap(find.byKey(const Key('jump-not-now')));
    await settle(tester, 6);
    expect(find.byKey(const Key('home-path')), findsOneWidget);
    expect(find.byKey(const Key('jump-title')), findsNothing);
  });

  testWidgets('locked Section 2: UP NEXT, then jump to it with a test', (
    tester,
  ) async {
    final repo = await pumpApp(tester, token: 'saved');
    await settle(tester, 20);
    final button = find.byKey(const Key('section-jump-2'));
    expect(find.byKey(const Key('up-next')), findsOneWidget);
    expect(find.text('UP NEXT'), findsOneWidget);
    await Scrollable.ensureVisible(tester.element(button), alignment: 0.5);
    await settle(tester, 4);

    await tester.tap(button);
    await settle(tester, 6);
    expect(
      find.text('Jump ahead to Section 2 and increase your Tiblingo Score!'),
      findsOneWidget,
    );
    expect(find.text('SECTION 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('jump-start')));
    await settle(tester, 10);
    expect(repo.jumpSessionSection, 2);
    await _answer(tester, 'I');
    await _answer(tester, 'you');
    await _answer(tester, 'he');

    expect(repo.jumpedSection, 2);
    expect(find.text('You jumped ahead to Section 2!'), findsOneWidget);
    expect(find.text('Great work! Section 2 is unlocked.'), findsOneWidget);
  });

  testWidgets("a jump test has no CAN'T LISTEN NOW", (tester) async {
    final repo = await pumpApp(tester, token: 'saved');
    repo.jumpSessionOverride = Session.fromJson({
      'title': 'Jump to Unit 2',
      'max_mistakes': 2,
      'exercises': [
        {
          'id': 24,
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
        },
      ],
    });
    await settle(tester, 20);
    await _openJumpTest(tester);
    expect(find.text('Tap what you hear'), findsOneWidget);
    expect(find.byKey(const Key('cant-listen')), findsNothing);
  });

  testWidgets('passing the jump test moves the learner ahead', (tester) async {
    final repo = await pumpApp(tester, token: 'saved');
    await settle(tester, 20);
    await _openJumpTest(tester);

    await _answer(tester, 'I');
    await _answer(tester, 'he'); // wrong (answer: you) — not re-asked
    await _answer(tester, 'he');

    final r = repo.jumped!;
    expect([r.unitId, r.correct, r.total], [2, 2, 3]);
    expect(r.mistakes, [22]);
    expect(find.text('You jumped ahead to Unit 2!'), findsOneWidget);
    expect(find.text('+20 XP'), findsOneWidget);
    await tester.tap(find.byKey(const Key('jump-result-continue')));
    await settle(tester, 20);
    expect(find.byKey(const Key('home-path')), findsOneWidget);
  });

  testWidgets('failing the jump test sends the learner back to their unit', (
    tester,
  ) async {
    final repo = await pumpApp(tester, token: 'saved');
    await settle(tester, 20);
    await _openJumpTest(tester);

    await _answer(tester, 'you'); // wrong
    await _answer(tester, 'I'); // wrong → out of mistakes, test ends early

    final r = repo.jumped!;
    expect([r.unitId, r.correct, r.total], [2, 0, 3]);
    expect(r.mistakes, [21, 22]);
    expect(find.text('Not quite yet!'), findsOneWidget);
    expect(find.text('BACK TO UNIT 1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('jump-result-continue')));
    await settle(tester, 20);
    expect(find.byKey(const Key('home-path')), findsOneWidget);
  });

  testWidgets('can jump two units ahead from the third unit\'s first node', (
    tester,
  ) async {
    final repo = await pumpApp(tester, token: 'saved');
    await settle(tester, 20);
    await tester.ensureVisible(find.byKey(const Key('node-5')));
    await settle(tester, 4);
    await tester.tap(find.byKey(const Key('node-5')));
    await settle(tester, 6);
    expect(
      find.text('Jump ahead to Unit 3 and increase your Tiblingo Score!'),
      findsOneWidget,
    );
    expect(find.text('UNIT 3'), findsOneWidget);

    await tester.tap(find.byKey(const Key('jump-start')));
    await settle(tester, 10);
    expect(repo.jumpSessionUnit, 3);
    await _answer(tester, 'you'); // wrong
    await _answer(tester, 'I'); // wrong → fails
    expect(repo.jumped!.unitId, 3);
    expect(find.text('BACK TO UNIT 1'), findsOneWidget);
  });
}
