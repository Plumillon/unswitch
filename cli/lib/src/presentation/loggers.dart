import 'dart:io';

import 'package:unswitch_core/unswitch_core.dart';

/// Reports errors on stderr; success stays quiet so command output is clean.
class StderrLogger implements Logger {
  @override
  void info(String message) {}

  @override
  void error(Object error, [StackTrace? stackTrace]) =>
      stderr.writeln('unswitch: $error');
}

/// For hooks: an agent may read hook output, so ingest never writes anything.
class SilentLogger implements Logger {
  @override
  void info(String message) {}

  @override
  void error(Object error, [StackTrace? stackTrace]) {}
}
