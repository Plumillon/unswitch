import 'package:unswitch_core/unswitch_core.dart';

class HistoryState {
  /// How many days the history covers, today included.
  final int days;
  final LoadHistoryEntity? history;

  /// Each day's fatigue score, for the days that have one.
  final Map<DateTime, int> fatigue;

  const HistoryState({this.days = 7, this.history, this.fatigue = const {}});
}
