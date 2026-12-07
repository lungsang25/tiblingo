import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  testWidgets('scrolling into another unit gives a selection haptic tick', (
    tester,
  ) async {
    // Count the haptic ticks (and nothing else: there is no sound).
    var cues = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          expect(call.arguments, 'HapticFeedbackType.selectionClick');
          cues++;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await pumpApp(tester, token: 'saved');
    await settle(tester, 20);
    expect(find.text('Form basic sentences'), findsWidgets);
    expect(cues, 0, reason: 'opening the path is silent');

    final path = find.byKey(const Key('home-path'));
    // Down into unit 2: the header changes and the cue plays once.
    for (var i = 0; i < 12 && cues == 0; i++) {
      await tester.drag(path, const Offset(0, -150));
      await tester.pump(const Duration(milliseconds: 700));
    }
    expect(cues, 1);
    await settle(tester, 10);

    // Back up into unit 1: plays again.
    for (var i = 0; i < 12 && cues == 1; i++) {
      await tester.drag(path, const Offset(0, 150));
      await tester.pump(const Duration(milliseconds: 700));
    }
    expect(cues, 2);
  });
}
