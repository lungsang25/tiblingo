import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/data/providers.dart';
import 'package:tiblingo/features/letters/letters_screen.dart';

void main() {
  testWidgets('a letter without a recording says so when played', (
    tester,
  ) async {
    // Tests have no audio plugin; let its global event stream open quietly.
    const events = MethodChannel('xyz.luan/audioplayers.global/events');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(events, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(events, null));

    final letter = Letter.fromJson(const {
      'id': 1,
      'char': 'ཀ',
      'wylie': 'ka',
      'category': 'consonant',
      'strength': 0,
      'audio': 'letters/not_recorded',
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lettersProvider.overrideWith((ref) async => [letter]),
        ],
        child: const MaterialApp(home: Scaffold(body: LettersScreen())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('letter-ka')));
    await tester.pumpAndSettle();
    expect(find.text('Letter audio is coming soon.'), findsNothing);
    await tester.tap(find.byKey(const Key('play-letter')));
    // Loading a clip is real async work, outside the test's fake clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Letter audio is coming soon.'), findsOneWidget);
  });
}
