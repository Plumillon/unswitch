import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../core/di/use_case_providers.dart';
import 'today_notifier.dart';

final checkInNotifierProvider = NotifierProvider<CheckInNotifier, DateTime?>(
  CheckInNotifier.new,
);

/// The end-of-day check-in: how tired the person feels, 1 to 5. Its state is
/// the day the person said "not now", if any.
class CheckInNotifier extends Notifier<DateTime?> {
  /// From when the question is offered: a convention for "end of the day"
  /// (decided 2026-11-02), not a figure from a study.
  static const int fromHour = 17;

  @override
  DateTime? build() => null;

  /// Asked once a day: after [fromHour], once the person was active today,
  /// until they answer or say not now. Never when [enabled] is false: the
  /// person turned the question off.
  bool isOffered(
    DailyReportEntity? today,
    DateTime now, {
    required bool enabled,
  }) =>
      enabled &&
      today != null &&
      today.activeAgents.isNotEmpty &&
      today.fatigue == null &&
      now.hour >= fromHour &&
      state != DailyReportBuilder.dayOf(now);

  void notNow(DateTime now) => state = DailyReportBuilder.dayOf(now);

  /// False when the score could not be recorded.
  Future<bool> record(int score) async {
    try {
      await ref
          .read(recordFatigueUseCaseProvider)
          .execute(param: RecordFatigueInput(score));
    } catch (_) {
      return false;
    }
    await ref.read(todayNotifierProvider.notifier).refresh();
    return true;
  }
}
