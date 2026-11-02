import '../clock.dart';
import '../entities/fatigue_entry_entity.dart';
import '../exceptions/fatigue_exception.dart';
import '../metrics/daily_report_builder.dart';
import '../repositories/fatigue_repository.dart';
import 'use_case.dart';

class RecordFatigueInput {
  final int score;

  /// The local day the score is about; null for today. A past day, when the
  /// person forgot to record it then.
  final DateTime? day;

  const RecordFatigueInput(this.score, {this.day});
}

/// A day's score is its last entry: recording again changes it. A past day
/// is recorded at its last second, so it wins over that day's earlier
/// entries.
class RecordFatigueUseCase
    extends FutureUseCase<RecordFatigueInput, FatigueEntryEntity> {
  final FatigueRepository _fatigueRepository;
  final Clock _clock;

  RecordFatigueUseCase(super._logger, this._fatigueRepository, this._clock);

  @override
  Future<FatigueEntryEntity> call({required RecordFatigueInput param}) async {
    if (param.score < FatigueEntryEntity.minScore ||
        param.score > FatigueEntryEntity.maxScore) {
      throw OutOfRangeFatigueException(param.score);
    }
    final now = _clock.now();
    final today = DailyReportBuilder.dayOf(now);
    final day = param.day == null
        ? today
        : DailyReportBuilder.dayOf(param.day!);
    if (day.isAfter(today)) throw FutureDayFatigueException(day);
    final timestamp = day == today
        ? now
        : DateTime(day.year, day.month, day.day, 23, 59, 59);
    final entry = FatigueEntryEntity(
      timestamp: timestamp.toUtc(),
      score: param.score,
    );
    await _fatigueRepository.append(entry);
    return entry;
  }
}

/// Each of the last [param] days (today first) with its score, null when
/// none was recorded.
class GetDailyFatigueUseCase
    extends FutureUseCase<int, List<(DateTime, int?)>> {
  final FatigueRepository _fatigueRepository;
  final Clock _clock;

  GetDailyFatigueUseCase(super._logger, this._fatigueRepository, this._clock);

  @override
  Future<List<(DateTime, int?)>> call({required int param}) async {
    // In the order recorded: the last entry of a day is its score.
    final entries = await _fatigueRepository.readAll();
    final last = <DateTime, int>{
      for (final entry in entries)
        DailyReportBuilder.dayOf(entry.timestamp): entry.score,
    };
    final today = DailyReportBuilder.dayOf(_clock.now());
    return [
      for (var i = 0; i < param; i++)
        () {
          final day = DateTime(today.year, today.month, today.day - i);
          return (day, last[day]);
        }(),
    ];
  }
}
