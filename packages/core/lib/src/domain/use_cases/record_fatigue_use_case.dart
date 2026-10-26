import '../clock.dart';
import '../entities/fatigue_entry_entity.dart';
import '../exceptions/fatigue_exception.dart';
import '../repositories/fatigue_repository.dart';
import 'use_case.dart';

class RecordFatigueUseCase extends FutureUseCase<int, FatigueEntryEntity> {
  final FatigueRepository _fatigueRepository;
  final Clock _clock;

  RecordFatigueUseCase(super._logger, this._fatigueRepository, this._clock);

  @override
  Future<FatigueEntryEntity> call({required int param}) async {
    if (param < FatigueEntryEntity.minScore ||
        param > FatigueEntryEntity.maxScore) {
      throw OutOfRangeFatigueException(param);
    }
    final entry = FatigueEntryEntity(
      timestamp: _clock.now().toUtc(),
      score: param,
    );
    await _fatigueRepository.append(entry);
    return entry;
  }
}
