abstract class WarningRepository {
  /// When the person was last warned in a chat, null if never.
  Future<DateTime?> lastWarnedAt();

  Future<void> markWarned(DateTime at);

  /// Asks for a test warning on the person's next prompt.
  Future<void> armTest();

  /// Whether a test warning was asked for; asking again needs [armTest].
  Future<bool> takeTest();
}
