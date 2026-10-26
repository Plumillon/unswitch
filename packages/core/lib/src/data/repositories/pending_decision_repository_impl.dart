import '../../domain/repositories/pending_decision_repository.dart';
import '../data_sources/file_data_source.dart';
import '../data_sources/mappers/pending_decision_mapper.dart';

class PendingDecisionRepositoryImpl implements PendingDecisionRepository {
  final FileDataSource _fileDataSource;
  final PendingDecisionMapper _pendingDecisionMapper;

  PendingDecisionRepositoryImpl(
    this._fileDataSource,
    this._pendingDecisionMapper,
  );

  @override
  Future<void> markPending(String sessionKey) async =>
      _fileDataSource.touch(_pendingDecisionMapper.mapFrom(sessionKey));

  @override
  Future<bool> clear(String sessionKey) async =>
      _fileDataSource.remove(_pendingDecisionMapper.mapFrom(sessionKey));
}
