import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  runApp(
    ProviderScope(
      // Don't auto-retry failed API calls; screens offer an explicit retry.
      retry: (retryCount, error) => null,
      child: const TiblingoApp(),
    ),
  );
}
