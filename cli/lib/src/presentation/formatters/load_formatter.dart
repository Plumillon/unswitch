import 'package:unswitch_core/unswitch_core.dart';

/// The words for the live load: the chat warning and `unswitch load`.
class LoadFormatter {
  const LoadFormatter();

  /// One calm paragraph: what was seen, what the studies say, and the one
  /// thing to do (the app's LoadGuideFormatter says the same).
  String warning(LoadEntity load) =>
      'Unswitch: overloaded. ${reasons(load).join(' ')} '
      'Pick one session. The others can wait 10 minutes.';

  /// The one-time test line.
  String testWarning() =>
      'Unswitch: test warning. Warnings reach this chat: when you are '
      'overloaded, one line like this appears as you send a prompt, at most '
      'once an hour.';

  List<String> reasons(LoadEntity load) {
    final rules = load.settings;
    final minutes = load.observed.inMinutes;
    final between = load.timeBetweenSwitches;
    return [
      if (load.signals.contains(LoadSignal.fastSwitching) && between != null)
        '${load.switches} switches between sessions in the last $minutes min, '
            'about one every ${_minutes(between)}. Getting back into a task '
            'takes 10 to 15 min.',
      if (load.signals.contains(LoadSignal.noBreak))
        'No ${rules.breakMinutes}-minute break in the last '
            '${rules.windowMinutes} min.',
      if (load.signals.contains(LoadSignal.manySessions))
        '${load.openSessions} sessions open at once.',
    ];
  }

  String level(LoadLevel level) => switch (level) {
    LoadLevel.steady => 'Steady',
    LoadLevel.stretched => 'Stretched',
    LoadLevel.overloaded => 'Overloaded',
  };

  /// `unswitch load`.
  String summary(LoadEntity load) {
    if (!load.isMeaningful) {
      return 'Too early to tell: '
          '${load.settings.minimumActiveMinutes} min of activity needed.\n';
    }
    final lines = [
      level(load.level),
      ...reasons(load).map((r) => '  $r'),
      '  ${load.switchesPerHour.toStringAsFixed(1)} switches an hour, '
          '${load.openSessions} sessions open.',
      if (load.excludedAgents.isNotEmpty)
        '  Switches without ${load.excludedAgents.join(', ')}.',
    ];
    return '${lines.join('\n')}\n';
  }

  /// Seconds under 2 minutes, where whole minutes would hide the pace.
  String _minutes(Duration duration) => duration < const Duration(minutes: 2)
      ? '${duration.inSeconds} s'
      : '${duration.inMinutes} min';
}
