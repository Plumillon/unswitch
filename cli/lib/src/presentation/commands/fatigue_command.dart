import 'dart:io';

import 'package:unswitch_core/unswitch_core.dart';

import '../../di/injector.dart';

/// `unswitch fatigue <1-5> [--day YYYY-MM-DD]`: today, or a past day the
/// person forgot. Recording again changes the day's score.
class FatigueCommand {
  static const String _usage =
      'Usage: unswitch fatigue <1-5> [--day YYYY-MM-DD]';

  Future<int> run(List<String> arguments) async {
    final args = [...arguments];
    DateTime? day;
    final at = args.indexOf('--day');
    if (at >= 0) {
      final value = at + 1 < args.length ? args[at + 1] : null;
      day = value == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)
          ? null
          : DateTime.tryParse(value);
      if (day == null) {
        stderr.writeln(_usage);
        return 64;
      }
      args.removeRange(at, at + 2);
    }
    final score = args.length == 1 ? int.tryParse(args.single) : null;
    if (score == null) {
      stderr.writeln(_usage);
      return 64;
    }
    try {
      await Injector().recordFatigueUseCase().execute(
        param: RecordFatigueInput(score, day: day),
      );
      stdout.writeln(
        'Fatigue $score recorded for '
        '${day == null ? 'today' : arguments[at + 1]}.',
      );
      return 0;
    } on OutOfRangeFatigueException {
      stderr.writeln('Fatigue must be a whole number from 1 to 5.');
      return 64;
    } on FutureDayFatigueException {
      stderr.writeln('That day has not come yet.');
      return 64;
    } catch (_) {
      return 1;
    }
  }
}
