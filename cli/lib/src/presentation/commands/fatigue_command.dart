import 'dart:io';

import 'package:unswitch_core/unswitch_core.dart';

import '../../di/injector.dart';

/// `unswitch fatigue <1-5>`.
class FatigueCommand {
  Future<int> run(List<String> arguments) async {
    final score = arguments.length == 1 ? int.tryParse(arguments.single) : null;
    if (score == null) {
      stderr.writeln('Usage: unswitch fatigue <1-5>');
      return 64;
    }
    try {
      await Injector().recordFatigueUseCase().execute(param: score);
      stdout.writeln('Fatigue $score recorded for today.');
      return 0;
    } on OutOfRangeFatigueException {
      stderr.writeln('Fatigue must be a whole number from 1 to 5.');
      return 64;
    } catch (_) {
      return 1;
    }
  }
}
