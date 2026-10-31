import 'package:test/test.dart';
import 'package:unswitch_core/unswitch_core.dart';

PaceEntity pace({required int minutes, double? perHour, int open = 1}) =>
    PaceEntity(
      activeTime: Duration(minutes: minutes),
      switchesPerHour: MetricResultEntity.complete(perHour),
      openSessions: open,
      prompts: const MetricResultEntity.complete(12),
      decisions: const MetricResultEntity.complete(0),
    );

void main() {
  test('says nothing before 30 minutes of activity', () {
    expect(pace(minutes: 20, perHour: 30).switchingFasterThanResuming, isFalse);
    expect(pace(minutes: 20, perHour: 30).isMeaningful, isFalse);
  });

  test('flags switching more often than the 10-minute resume time', () {
    final fast = pace(minutes: 60, perHour: 8);
    expect(fast.timeBetweenSwitches, const Duration(minutes: 7, seconds: 30));
    expect(fast.switchingFasterThanResuming, isTrue);

    expect(pace(minutes: 60, perHour: 6).switchingFasterThanResuming, isFalse);
    expect(pace(minutes: 60, perHour: 0).switchingFasterThanResuming, isFalse);
  });

  test('more sessions than usual means more than 3', () {
    expect(pace(minutes: 60, open: 3).moreSessionsThanUsual, isFalse);
    expect(pace(minutes: 60, open: 4).moreSessionsThanUsual, isTrue);
  });
}
