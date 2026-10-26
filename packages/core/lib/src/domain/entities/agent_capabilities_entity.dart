import 'event_type.dart';

/// The canonical events an agent's adapter is able to emit.
class AgentCapabilitiesEntity {
  final String agent;
  final String adapterVersion;
  final Set<EventType> emits;

  const AgentCapabilitiesEntity({
    required this.agent,
    required this.adapterVersion,
    required this.emits,
  });
}
