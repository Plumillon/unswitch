import '../../../domain/entities/event_type.dart';

/// What an adapter extracts from a native payload. [workingDirectory] never
/// leaves the data layer: it is hashed into a project key before storage.
class NativeSignalDto {
  final EventType type;
  final String agent;
  final String adapterVersion;
  final String nativeSessionId;
  final String? workingDirectory;

  const NativeSignalDto({
    required this.type,
    required this.agent,
    required this.adapterVersion,
    required this.nativeSessionId,
    required this.workingDirectory,
  });
}
