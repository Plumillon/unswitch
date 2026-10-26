/// The canonical events every agent is translated into.
enum EventType {
  sessionStart,
  sessionEnd,
  humanInput,
  agentNeedsInput,
  agentDone,

  /// The agent works again after asking for a decision: the person answered
  /// outside a typed prompt (a permission dialog, for example).
  agentWorking,
}
