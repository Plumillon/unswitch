import '../entities/agent_signal_entity.dart';

abstract class AgentSignalRepository {
  /// Reads the native payload an agent just sent for [nativeEvent] and
  /// translates it: [hook] is null when the event has no canonical meaning;
  /// [fromTranscript] holds the prompts the person sent since the last read
  /// of that session's transcript, for agents counted that way.
  ///
  /// Throws [UnknownAgentException] when no adapter is registered for [agent].
  Future<({AgentSignalEntity? hook, List<AgentSignalEntity> fromTranscript})>
  readSignals({required String agent, required String nativeEvent});

  /// Once [readSignals]'s transcript prompts are stored: they are not read
  /// again. Until then the transcript stays locked for other hooks.
  Future<void> commitTranscript();

  /// When storing them failed: the next read returns them again.
  Future<void> releaseTranscript();
}
