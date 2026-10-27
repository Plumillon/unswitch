import '../../domain/entities/load_settings_entity.dart';
import '../../domain/repositories/load_settings_repository.dart';
import '../data_sources/file_data_source.dart';
import '../data_sources/mappers/load_settings_mapper.dart';

class LoadSettingsRepositoryImpl implements LoadSettingsRepository {
  static const String fileName = 'settings.json';

  final FileDataSource _fileDataSource;
  final LoadSettingsMapper _loadSettingsMapper;

  LoadSettingsRepositoryImpl(this._fileDataSource, this._loadSettingsMapper);

  @override
  Future<LoadSettingsEntity> read() async =>
      _tryMap(_fileDataSource.readText(fileName));

  @override
  Future<void> save(LoadSettingsEntity settings) async =>
      _fileDataSource.writeText(fileName, _loadSettingsMapper.mapTo(settings));

  @override
  Stream<LoadSettingsEntity> watch() =>
      _fileDataSource.watchText(fileName).map(_tryMap).distinct();

  /// A missing or unreadable file means the study defaults.
  LoadSettingsEntity _tryMap(String? text) {
    if (text == null) return LoadSettingsEntity.studyDefaults;
    try {
      return _loadSettingsMapper.mapFrom(text);
    } on FormatException {
      return LoadSettingsEntity.studyDefaults;
    }
  }
}
