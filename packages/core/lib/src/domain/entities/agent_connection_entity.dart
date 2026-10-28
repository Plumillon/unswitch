/// Whether an agent, configured at [location], sends its events to Unswitch.
class AgentConnectionEntity {
  final String agent;

  /// Where that agent's configuration lives (a file path, for example).
  final String location;
  final bool connected;

  /// The `unswitch` executable its hooks call, when connected.
  final String? ingestCommand;

  /// What the person still has to do in the agent itself, when connected.
  final String? nextStep;

  const AgentConnectionEntity({
    required this.agent,
    required this.location,
    required this.connected,
    this.ingestCommand,
    this.nextStep,
  });
}
