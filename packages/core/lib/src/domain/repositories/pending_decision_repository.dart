/// Sessions whose agent asked for a decision that has not been answered yet.
/// Lets `agent.working` be recorded once per answer, not once per tool call.
abstract class PendingDecisionRepository {
  Future<void> markPending(String sessionKey);

  /// Returns whether [sessionKey] was pending.
  Future<bool> clear(String sessionKey);
}
