import 'dart:io';

import 'package:unswitch_core/unswitch_core.dart';

import '../../di/injector.dart';

/// `unswitch test-warning`: for 10 minutes, every session that sends a
/// prompt shows one test line.
class TestWarningCommand {
  Future<int> run(List<String> arguments) async {
    try {
      await Injector().armTestWarningUseCase().execute(param: null);
      stdout.writeln(
        'For the next ${TestWarningEntity.lifetime.inMinutes} min, every '
        'session where you send a prompt shows one test line (in agents that '
        'can show messages in their chat: Claude Code). Check where it was '
        'shown with: unswitch status',
      );
      return 0;
    } catch (_) {
      return 1;
    }
  }
}
