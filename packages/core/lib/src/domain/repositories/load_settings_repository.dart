import '../entities/load_settings_entity.dart';

abstract class LoadSettingsRepository {
  /// The saved settings, or [LoadSettingsEntity.studyDefaults] when none are.
  Future<LoadSettingsEntity> read();

  Future<void> save(LoadSettingsEntity settings);

  /// The saved settings, then again each time they change.
  Stream<LoadSettingsEntity> watch();
}
