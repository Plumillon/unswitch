import 'package:unswitch_core/unswitch_core.dart';

import 'dashboard_formatter.dart';
import 'load_guide_formatter.dart';

/// The words of a warning's system notification.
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
    final reasons = load == null
        ? const <String>[]
        : [
            for (final row in const DashboardFormatter().signals(load))
              if (row.level != LoadLevel.steady) '${row.title}: ${row.value}',
          ];
    final action = load == null
        ? null
        : const LoadGuideFormatter().action(load);
    return [
      ...reasons,
      action ?? 'Slower is fine: agents can wait.',
    ].join('\n');
  }
}
