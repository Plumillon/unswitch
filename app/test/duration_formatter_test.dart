import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/presentation/formatters/duration_formatter.dart';

void main() {
  const format = DurationFormatter();

  test('durations', () {
    expect(format.duration(Duration.zero), '0 min');
    expect(format.duration(const Duration(minutes: 45)), '45 min');
    expect(format.duration(const Duration(hours: 2)), '2 h');
    expect(format.duration(const Duration(hours: 2, minutes: 5)), '2 h 05 min');
  });

  test('days and shares', () {
    expect(format.day(DateTime(2026, 10, 26)), 'Mon 26 Oct');
    expect(format.axisDay(DateTime(2026, 10, 26), week: true), 'Mon');
    expect(format.axisDay(DateTime(2026, 10, 26), week: false), '26');
    expect(format.share(0.184), '18%');
    expect(format.share(null), '-');
  });
}
