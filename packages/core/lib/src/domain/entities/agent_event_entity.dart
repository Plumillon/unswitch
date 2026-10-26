import 'event_type.dart';

class AgentEventEntity {
  static const int currentSchemaVersion = 1;

  final DateTime timestamp;
  final EventType type;
  final String agent;
  final String sessionKey;
  final String project;
  final String adapterVersion;
  final int schemaVersion;

  const AgentEventEntity({
    required this.timestamp,
    required this.type,
    required this.agent,
    required this.sessionKey,
    required this.project,
    required this.adapterVersion,
    this.schemaVersion = currentSchemaVersion,
  });

  /// A native session id is only unique within its agent, so the key carries both.
  static String sessionKeyOf({
    required String agent,
    required String nativeSessionId,
  }) => '$agent:$nativeSessionId';
}
