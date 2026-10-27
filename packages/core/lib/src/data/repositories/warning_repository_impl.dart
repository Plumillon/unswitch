import '../../domain/repositories/warning_repository.dart';
import '../data_sources/file_data_source.dart';
import '../../domain/entities/test_warning_entity.dart';
import '../data_sources/mappers/test_warning_mapper.dart';
import '../data_sources/mappers/warning_time_mapper.dart';

class WarningRepositoryImpl implements WarningRepository {
  static const String fileName = 'last-warning';
  static const String testFileName = 'test-warning';

  final FileDataSource _fileDataSource;
  final WarningTimeMapper _warningTimeMapper;
  final TestWarningMapper _testWarningMapper;

  WarningRepositoryImpl(
    this._fileDataSource,
    this._warningTimeMapper, [
    this._testWarningMapper = const TestWarningMapper(),
  ]);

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
  Future<TestWarningEntity?> readTest() async {
    final text = _fileDataSource.readText(testFileName);
    if (text == null) return null;
    try {
      return _testWarningMapper.mapFrom(text);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveTest(TestWarningEntity test) async =>
      _fileDataSource.writeText(testFileName, _testWarningMapper.mapTo(test));

  @override
  Future<void> markWarned(DateTime at) async =>
      _fileDataSource.writeText(fileName, _warningTimeMapper.mapTo(at));
}
