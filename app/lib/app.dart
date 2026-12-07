import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/safe_area_inset.dart';
import 'core/theme.dart';

class TiblingoApp extends ConsumerWidget {
  const TiblingoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'tiblingo',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        // Web on an iPhone: add the home-indicator bar's height, which Flutter
        // doesn't see, so SafeArea keeps buttons and the menu above it.
        final media = MediaQuery.of(context);
        final inset = bottomSafeAreaInset();
        if (inset > media.padding.bottom) {
          child = MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(bottom: inset),
              viewPadding: media.viewPadding.copyWith(bottom: inset),
            ),
            child: child!,
          );
        }
        // Keep a phone-width column on tablets and the web preview.
        return ColoredBox(
          color: Colors.white,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
