abstract class WarningRepository {
  /// When the person was last warned in a chat, null if never.
  Future<DateTime?> lastWarnedAt();

  Future<void> markWarned(DateTime at);
}
