/// Durations and days as the window shows them.
class DurationFormatter {
  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  const DurationFormatter();

  /// "2 h 15 min", "45 min", "0 min".
  String duration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours == 0) return '$minutes min';
    return minutes == 0
        ? '$hours h'
        : '$hours h ${minutes.toString().padLeft(2, '0')} min';
  }

  /// "Mon 26 Oct".
  String day(DateTime day) =>
      '${_weekdays[day.weekday - 1]} ${day.day} ${_months[day.month - 1]}';

  /// Axis label: weekday initial for a week, day of month otherwise.
  String axisDay(DateTime day, {required bool week}) =>
      week ? _weekdays[day.weekday - 1] : '${day.day}';

  /// "18%".
  String share(double? share) =>
      share == null ? '-' : '${(share * 100).round()}%';
}
