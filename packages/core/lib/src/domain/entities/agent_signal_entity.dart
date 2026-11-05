import 'event_type.dart';

/// What an agent reported, already translated to a canonical event, before it
/// is timestamped and stored.
class AgentSignalEntity {
  final EventType type;
  final String agent;
  final String nativeSessionId;
  final String project;
  final String adapterVersion;

  /// When it happened, if known (a transcript line); null for now.
  final DateTime? timestamp;

  /// False for a prompt submission not stored: see [NativeSignalDto].
  final bool recorded;

  const AgentSignalEntity({
    required this.type,
    required this.agent,
    required this.nativeSessionId,
    required this.project,
    required this.adapterVersion,
    this.timestamp,
    this.recorded = true,
  });
}
