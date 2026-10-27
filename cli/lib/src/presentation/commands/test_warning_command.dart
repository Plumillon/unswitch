import 'dart:io';

import '../../di/injector.dart';

/// `unswitch test-warning`: the next prompt shows a one-time test line.
class TestWarningCommand {
  Future<int> run(List<String> arguments) async {
    try {
      await Injector().armTestWarningUseCase().execute(param: null);
      stdout.writeln(
        'Send a prompt in any connected session: it shows a one-time test '
        'line (agents that can show messages in their chat: Claude Code).',
      );
      return 0;
    } catch (_) {
      return 1;
    }
  }
}
