/// What Unswitch says back to an agent from inside its hook.
abstract class AgentReplyRepository {
  /// Whether [agent] can show the person a message directly, without going
  /// through the model.
  bool canWarn(String agent);

  /// Shows [message] to the person, in [agent]'s chat.
  Future<void> warn(String agent, String message);
}
