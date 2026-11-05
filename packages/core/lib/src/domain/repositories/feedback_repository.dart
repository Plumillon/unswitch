/// A report the person sends to the developer themselves, however they like:
/// their words, versions, connected agents, figures, and how their agents
/// report prompts. Never a prompt or a message.
abstract class FeedbackRepository {
  /// Whether hook calls and transcript structure are being noted for it.
  Future<bool> isNotingPrompts();

  /// Off deletes what was noted.
  Future<void> setNotingPrompts(bool on);

  /// Writes the report with the person's [feedback]; returns its path.
  Future<String> createReport(String feedback);

  /// Shows the file in the system's file manager.
  Future<void> reveal(String path);
}
