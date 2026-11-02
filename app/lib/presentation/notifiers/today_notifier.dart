import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../core/di/use_case_providers.dart';
import 'attention_notifier.dart';

final todayNotifierProvider =
    NotifierProvider<TodayNotifier, DailyReportEntity?>(TodayNotifier.new);

/// Today's full report, rebuilt as the live state changes (at most every
/// [_minimumInterval]: it reads the day's events).
class TodayNotifier extends Notifier<DailyReportEntity?> {
  static const Duration _minimumInterval = Duration(seconds: 15);
  DateTime? _lastBuilt;

  @override
  DailyReportEntity? build() {
    ref.listen(attentionNotifierProvider, (_, _) => _refresh());
    _refresh(force: true);
    return null;
  }

  /// Rebuilds now, after the person recorded something.
  Future<void> refresh() => _refresh(force: true);

  Future<void> _refresh({bool force = false}) async {
    final now = DateTime.now();
    final last = _lastBuilt;
    if (!force && last != null && now.difference(last) < _minimumInterval) {
      return;
    }
    _lastBuilt = now;
    try {
      final reports = await ref
          .read(buildDailyReportsUseCaseProvider)
          .execute(param: 1);
      state = reports.single;
    } catch (_) {
      // Keeps the last report shown.
    }
  }
}
