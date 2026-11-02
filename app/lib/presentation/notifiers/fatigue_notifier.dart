import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../core/di/use_case_providers.dart';
import 'today_notifier.dart';

final fatigueNotifierProvider =
    NotifierProvider<FatigueNotifier, List<(DateTime, int?)>>(
      FatigueNotifier.new,
    );

/// The last [days] days and their fatigue score, to record or correct one,
/// today or a day the person forgot.
class FatigueNotifier extends Notifier<List<(DateTime, int?)>> {
  static const int days = 7;

  @override
  List<(DateTime, int?)> build() {
    load();
    return const [];
  }

  Future<void> load() async {
    try {
      state = await ref
          .read(getDailyFatigueUseCaseProvider)
          .execute(param: days);
    } catch (_) {
      // Keeps what is shown.
    }
  }

  /// False when the score could not be recorded.
  Future<bool> record(DateTime day, int score) async {
    try {
      await ref
          .read(recordFatigueUseCaseProvider)
          .execute(param: RecordFatigueInput(score, day: day));
    } catch (_) {
      return false;
    }
    await load();
    await ref.read(todayNotifierProvider.notifier).refresh();
    return true;
  }
}
