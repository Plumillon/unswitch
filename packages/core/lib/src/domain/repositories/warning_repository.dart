import '../entities/test_warning_entity.dart';

abstract class WarningRepository {
  /// When the person was last warned in a chat, null if never.
  Future<DateTime?> lastWarnedAt();

  Future<void> markWarned(DateTime at);

  /// The test warning last asked for, if any.
  Future<TestWarningEntity?> readTest();

  Future<void> saveTest(TestWarningEntity test);
}
