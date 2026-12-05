import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/data/models.dart';

import 'fakes.dart';

void main() {
  testWidgets('a lesson with no pages yet shows "Lesson coming up"', (
    tester,
  ) async {
    final repo = await pumpApp(tester, token: 'saved');
    repo.lessonDetail = LessonDetail.fromJson({
      'id': 1,
      'kind': 'lesson',
      'title': 'Lesson 2',
      'xp_reward': 10,
      'unit_title': 'Form basic sentences',
      'character_key': 'host1',
      'exercises': [],
    });
    await settle(tester, 20);
    await tester.tap(find.byKey(const Key('node-1')));
    await settle(tester, 4);
    await tester.tap(find.byKey(const Key('popover-start')));
    await settle(tester, 10);

    expect(find.byKey(const Key('lesson-coming-up')), findsOneWidget);
    expect(find.textContaining('Lesson coming up!'), findsOneWidget);
    expect(find.byKey(const Key('check')), findsNothing);

    await tester.tap(find.byKey(const Key('coming-up-back')));
    await settle(tester, 10);
    expect(find.byKey(const Key('lesson-coming-up')), findsNothing);
    expect(find.byKey(const Key('node-1')), findsOneWidget);
    expect(repo.completed, isNull); // nothing is recorded
  });
}
