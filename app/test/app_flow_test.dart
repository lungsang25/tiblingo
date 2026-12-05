import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  testWidgets(
    'new learner: welcome → 7 questions → create profile → home path',
    (tester) async {
      final repo = await pumpApp(tester);
      await settle(tester, 20); // splash
      expect(
        find.text('The free, fun, and effective way\nto learn Tibetan!'),
        findsOneWidget,
      );

      await tester.tap(find.text('GET STARTED'));
      await settle(tester);
      expect(find.textContaining("Hi there! I'm"), findsOneWidget);
      await tester.tap(find.text('CONTINUE'));
      await settle(tester);
      expect(find.textContaining('6 quick questions'), findsOneWidget);
      await tester.tap(find.text('CONTINUE'));
      await settle(tester);

      Future<void> answer(String option) async {
        await tester.tap(find.text(option));
        await tester.pump();
        await tester.tap(find.text('CONTINUE'));
        await settle(tester);
      }

      await answer('Friends/family');
      await answer('Connect with my culture');
      await answer("I'm new to Tibetan");
      expect(find.text("Here's what you can achieve!"), findsOneWidget);
      await tester.tap(find.text('CONTINUE'));
      await settle(tester);
      await answer('15 min / day');
      await tester.tap(find.text('REMIND ME TO PRACTICE'));
      await settle(tester);
      await answer('Start from scratch');

      expect(find.text('Create your profile'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'learner@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'secret123',
      );
      await tester.tap(find.text('CREATE ACCOUNT'));
      await settle(tester, 20);

      expect(repo.registeredOnboarding, {
        'source': 'friends',
        'motivation': 'culture',
        'proficiency': 0,
        'daily_goal_min': 15,
        'notifications': true,
      });
      expect(find.byKey(const Key('home-path')), findsOneWidget);
      expect(find.byKey(const Key('unit-header-title')), findsOneWidget);
      expect(find.text('Form basic sentences'), findsOneWidget);
    },
  );

  testWidgets('home shows node states, unit divider and locked Section 2', (
    tester,
  ) async {
    await pumpApp(tester, token: 'saved');
    await settle(tester, 20);

    expect(find.text('START'), findsOneWidget); // only the current node bounces
    expect(find.text('Talk about food'), findsOneWidget); // unit divider
    await tester.scrollUntilVisible(
      find.byKey(const Key('section-card-2')),
      300,
      scrollable: find.descendant(
        of: find.byKey(const Key('home-path')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('UP NEXT'), findsOneWidget);
    expect(find.byKey(const Key('section-jump-2')), findsOneWidget);
    expect(find.textContaining('Order at a restaurant'), findsNothing);
    expect(
      find.text(
        'Learn words, phrases, and grammar concepts for basic interactions',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'a lesson part-way done says CONTINUE and which session is next',
    (tester) async {
      final repo = await pumpApp(tester, token: 'saved');
      repo.firstSessionsDone = 1;
      await settle(tester, 20);

      expect(find.text('CONTINUE'), findsOneWidget);
      expect(find.text('START'), findsNothing);
      expect(find.byKey(const Key('node-progress-ring')), findsOneWidget);
      await tester.tap(find.byKey(const Key('node-1')));
      await settle(tester, 4);
      expect(find.text('Session 2 of 4'), findsOneWidget);
    },
  );

  testWidgets('locked node popover explains how to unlock', (tester) async {
    await pumpApp(tester, token: 'saved');
    await settle(tester, 20);
    await tester.tap(find.byKey(const Key('node-2')));
    await settle(tester, 4);
    expect(
      find.text('Complete all levels above to unlock this!'),
      findsOneWidget,
    );
  });

  testWidgets('complete a lesson end to end', (tester) async {
    final repo = await pumpApp(tester, token: 'saved');
    await settle(tester, 20);

    await tester.tap(find.byKey(const Key('node-1')));
    await settle(tester, 4);
    await tester.tap(find.byKey(const Key('popover-start')));
    await settle(tester, 10);

    // Exercise 1: pick the wrong answer first — it should be re-asked at the end.
    expect(find.text('What does this mean?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('option-you')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('check')));
    await settle(tester, 3);
    expect(find.text('Correct answer:'), findsOneWidget);
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 3);

    // Exercise 2: build the Tibetan sentence from the word bank.
    expect(find.text('Write this in Tibetan'), findsOneWidget);
    await tester.tap(find.byKey(const Key('token-1'))); // ང་
    await tester.tap(find.byKey(const Key('token-2'))); // སློབ་ཕྲུག་
    await tester.tap(find.byKey(const Key('token-0'))); // ཡིན།
    await tester.pump();
    await tester.tap(find.byKey(const Key('check')));
    await settle(tester, 3);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            const [
              'Awesome!',
              'Nicely done!',
              'Great job!',
              'Amazing!',
            ].contains(w.data),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 3);

    // Out of new exercises: "Let's fix some mistakes", then exercise 1 again.
    expect(find.byKey(const Key('fix-mistakes')), findsOneWidget);
    expect(
      find.text("Let's fix some mistakes. No hearts needed!"),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 3);
    expect(find.byKey(const Key('fix-mistakes')), findsNothing);
    await tester.tap(find.byKey(const Key('option-I')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('check')));
    await settle(tester, 3);
    await tester.tap(find.byKey(const Key('continue')));
    await settle(tester, 10);

    expect(repo.completed!.correct, 1);
    expect(repo.completed!.total, 2);
    expect(repo.completed!.mistakes, [11]);
    expect(find.text('Lesson complete!'), findsOneWidget);
    expect(find.text('15'), findsWidgets);
    expect(find.text('50%'), findsOneWidget);

    await tester.tap(find.byKey(const Key('complete-continue')));
    await settle(tester, 20);
    expect(find.byKey(const Key('home-path')), findsOneWidget);
  });
}
