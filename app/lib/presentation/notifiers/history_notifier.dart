import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/use_case_providers.dart';
import 'fatigue_notifier.dart';
import 'settings_notifier.dart';
import 'states/history_state.dart';

final historyNotifierProvider = NotifierProvider<HistoryNotifier, HistoryState>(
  HistoryNotifier.new,
);

class HistoryNotifier extends Notifier<HistoryState> {
  int _days = 7;

  @override
  HistoryState build() {
    // Replayed with the current rules: rebuilt when they change.
    ref.watch(settingsNotifierProvider.select((s) => s.load));
    // A fatigue score recorded or corrected shows at once.
    ref.listen(fatigueNotifierProvider, (_, _) => _load());
    _load();
    return HistoryState(days: _days);
  }

  Future<void> showDays(int days) async {
    _days = days;
    state = HistoryState(days: days);
    await _load();
  }

  Future<void> refresh() => _load();

  Future<void> _load() async {
    final days = _days;
    try {
      final history = await ref
          .read(buildLoadHistoryUseCaseProvider)
          .execute(param: days);
      final scores = await ref
          .read(getDailyFatigueUseCaseProvider)
          .execute(param: days);
      if (days == _days) {
        state = HistoryState(
          days: days,
          history: history,
          fatigue: {for (final (day, score) in scores) day: ?score},
        );
      }
    } catch (_) {
      // Keeps the last history shown.
    }
  }
}
