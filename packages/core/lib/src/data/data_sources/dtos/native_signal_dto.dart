import '../../../domain/entities/event_type.dart';

/// What an adapter extracts from a native payload. [workingDirectory] never
/// leaves the data layer: it is hashed into a project key before storage.
class NativeSignalDto {
  final EventType type;
  final String agent;
  final String adapterVersion;
  final String nativeSessionId;
  final String? workingDirectory;

  /// When it happened, if the source says (a transcript line); null for now.
  final DateTime? timestamp;

  /// False for a prompt submission whose sender is not known yet: it marks
  /// the moment a warning may be shown, and is not stored. The prompt itself
  /// is counted from the agent's transcript, which says who sent it.
  final bool recorded;

  const NativeSignalDto({
    required this.type,
    required this.agent,
    required this.adapterVersion,
    required this.nativeSessionId,
    required this.workingDirectory,
    this.timestamp,
    this.recorded = true,
  });
}
