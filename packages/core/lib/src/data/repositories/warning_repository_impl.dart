import '../../domain/repositories/warning_repository.dart';
import '../data_sources/file_data_source.dart';
import '../data_sources/mappers/warning_time_mapper.dart';

class WarningRepositoryImpl implements WarningRepository {
  static const String fileName = 'last-warning';
  static const String testFileName = 'test-warning';

  final FileDataSource _fileDataSource;
  final WarningTimeMapper _warningTimeMapper;

  WarningRepositoryImpl(this._fileDataSource, this._warningTimeMapper);

  @override
  Future<DateTime?> lastWarnedAt() async {
    final text = _fileDataSource.readText(fileName);
    if (text == null) return null;
    try {
      return _warningTimeMapper.mapFrom(text);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> armTest() async => _fileDataSource.touch(testFileName);

  @override
  Future<bool> takeTest() async => _fileDataSource.remove(testFileName);

  @override
  Future<void> markWarned(DateTime at) async =>
      _fileDataSource.writeText(fileName, _warningTimeMapper.mapTo(at));
}
