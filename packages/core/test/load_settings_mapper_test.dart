import 'package:test/test.dart';
import 'package:unswitch_core/data.dart';
import 'package:unswitch_core/unswitch_core.dart';

void main() {
  const mapper = LoadSettingsMapper();

  test('the fatigue check-in is on unless the file turns it off', () {
    expect(mapper.mapFrom('{}').fatigueCheckIn, isTrue);
    expect(
      mapper.mapFrom('{"fatigue_check_in": false}').fatigueCheckIn,
      isFalse,
    );
  });

  test('every setting survives a save and a read', () {
    const settings = LoadSettingsEntity(
      breakMinutes: 7,
      fatigueCheckIn: false,
      warningsDisabledFor: {'b', 'a'},
    );
    expect(mapper.mapFrom(mapper.mapTo(settings)), settings);
  });
}
