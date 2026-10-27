import 'load_entity.dart';

/// One local calendar day of the load indicator, replayed from its events.
class DailyLoadEntity {
  /// Local calendar day, at midnight.
  final DateTime day;
  final Map<LoadLevel, Duration> timeByLevel;

  /// The longest continuous time overloaded that day.
  final Duration longestOverloaded;

  const DailyLoadEntity({
    required this.day,
    required this.timeByLevel,
    required this.longestOverloaded,
  });

  Duration timeAt(LoadLevel level) => timeByLevel[level] ?? Duration.zero;

  /// Time the indicator had something to say: active long enough.
  Duration get activeTime =>
      timeByLevel.values.fold(Duration.zero, (sum, time) => sum + time);
}

/// Several days, oldest first, with their totals.
class LoadHistoryEntity {
  final List<DailyLoadEntity> days;

  const LoadHistoryEntity(this.days);

  Duration timeAt(LoadLevel level) =>
      days.fold(Duration.zero, (sum, day) => sum + day.timeAt(level));

  Duration get activeTime =>
      days.fold(Duration.zero, (sum, day) => sum + day.activeTime);

  /// Share of active time spent at [level], null without active time.
  double? shareAt(LoadLevel level) => activeTime == Duration.zero
      ? null
      : timeAt(level).inSeconds / activeTime.inSeconds;

  Duration get longestOverloaded => days.fold(
    Duration.zero,
    (longest, day) =>
        day.longestOverloaded > longest ? day.longestOverloaded : longest,
  );
}
