import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/presentation/formatters/notification_formatter.dart';
import 'package:unswitch_core/unswitch_core.dart';

void main() {
  const format = NotificationFormatter();

  test('a test says warnings reach you', () {
    expect(format.title(WarningKind.test), 'Unswitch: test warning');
    expect(
      format.body(WarningKind.test, null),
      startsWith('Warnings reach you'),
    );
  });

  test('an overload names what is above steady, then gives permission', () {
    const load = LoadEntity(
      settings: LoadSettingsEntity.studyDefaults,
      level: LoadLevel.overloaded,
      signals: {LoadSignal.fastSwitching, LoadSignal.veryFastSwitching},
      isMeaningful: true,
      observed: Duration(minutes: 30),
      switches: 20,
      switchesPerHour: 40,
      openSessions: 2,
      longestGap: Duration(minutes: 10),
    );
    expect(format.title(WarningKind.overload), 'Unswitch: you are overloaded');
    expect(
      format.body(WarningKind.overload, load),
      'Switches between sessions: 40.0 an hour\n'
      'Pick one session. The others can wait 10 minutes.',
    );
  });
}
