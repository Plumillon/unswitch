/// Whether an agent, configured at [location], sends its events to Unswitch.
class AgentConnectionEntity {
  final String agent;

  /// Where that agent's configuration lives (a file path, for example).
  final String location;
  final bool connected;

  /// The `unswitch` executable its hooks call, when connected.
  final String? ingestCommand;

  const AgentConnectionEntity({
    required this.agent,
    required this.location,
    required this.connected,
    this.ingestCommand,
  });
}
