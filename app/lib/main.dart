import 'package:flutter/material.dart';

import 'app.dart';

/// Entry point. The tab can be deep-linked for demos and screenshots:
/// `/?tab=pipeline`, `/?tab=contacts`, `/?tab=tasks`.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (FlutterErrorDetails details) {
    // ignore: avoid_print
    print('FLUTTER_ERROR: ${details.exceptionAsString()}\n${details.stack}');
  };
  final String tab = Uri.base.queryParameters['tab'] ?? 'dashboard';
  final int index = switch (tab) {
    'pipeline' => 1,
    'contacts' => 2,
    'tasks' => 3,
    _ => 0,
  };
  runApp(NexusCrmApp(initialIndex: index));
}
