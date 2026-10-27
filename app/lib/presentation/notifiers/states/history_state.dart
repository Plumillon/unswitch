import 'package:unswitch_core/unswitch_core.dart';

class HistoryState {
  /// How many days the history covers, today included.
  final int days;
  final LoadHistoryEntity? history;

  const HistoryState({this.days = 7, this.history});
}
