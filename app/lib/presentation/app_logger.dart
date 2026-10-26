import 'package:flutter/foundation.dart';
import 'package:unswitch_core/unswitch_core.dart';

class AppLogger implements Logger {
  @override
  void info(String message) {}

  @override
  void error(Object error, [StackTrace? stackTrace]) =>
      debugPrint('Unswitch: $error');
}
