import '../../domain/entities/fatigue_entry_entity.dart';
import '../../domain/repositories/fatigue_repository.dart';
import '../data_sources/file_data_source.dart';
import '../data_sources/mappers/fatigue_entry_mapper.dart';

class FatigueRepositoryImpl implements FatigueRepository {
  static const String fileName = 'fatigue.jsonl';

  final FileDataSource _fileDataSource;
  final FatigueEntryMapper _fatigueEntryMapper;

  FatigueRepositoryImpl(this._fileDataSource, this._fatigueEntryMapper);

  @override
  Future<void> append(FatigueEntryEntity entry) async =>
      _fileDataSource.appendLine(fileName, _fatigueEntryMapper.mapTo(entry));

  @override
  Future<List<FatigueEntryEntity>> readAll() async => [
    for (final line in _fileDataSource.readLines(fileName)) ?_tryMap(line),
  ];

  FatigueEntryEntity? _tryMap(String line) {
    try {
      return _fatigueEntryMapper.mapFrom(line);
    } on FormatException {
      return null;
    }
  }
}
