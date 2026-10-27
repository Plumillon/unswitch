import '../entities/shown_warning_entity.dart';
import '../entities/test_warning_entity.dart';

abstract class WarningRepository {
  /// When the person was last warned in a chat, null if never.
  Future<DateTime?> lastWarnedAt();

  Future<void> markWarned(DateTime at);

  /// The test warning last asked for, if any.
  Future<TestWarningEntity?> readTest();

  Future<void> saveTest(TestWarningEntity test);

  /// Records a warning that reached a chat.
  Future<void> recordShown(ShownWarningEntity warning);

  /// Each warning recorded from now on, as it is recorded.
  Stream<ShownWarningEntity> watchShown();
}
