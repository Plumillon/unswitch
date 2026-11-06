import 'package:unswitch_core/unswitch_core.dart';

import 'level_formatter.dart';

/// The words of a warning's system notification: what is past its limit,
/// then the one thing to do.
class NotificationFormatter {
  const NotificationFormatter();

  String title(WarningKind kind) => switch (kind) {
    WarningKind.test => 'Unswitch: test warning',
    WarningKind.overload => 'Unswitch: you are overloaded',
  };

  String body(WarningKind kind, LoadEntity? load) {
    if (kind == WarningKind.test) {
      return 'Warnings reach you: when you are overloaded, this appears as '
          'you send a prompt, at most once an hour.';
    }
    if (load == null) return 'Slower is fine: agents can wait.';
    const format = LevelFormatter();
    final reasons = [
      for (final figure in format.figures(load))
        if (figure.hint == FigureHint.high)
          figure.label == 'pause'
              ? 'No ${load.settings.breakMinutes}-minute break'
              : '${figure.value} ${figure.label}',
    ];
    return [...reasons, format.action(load)].join('\n');
  }
}
