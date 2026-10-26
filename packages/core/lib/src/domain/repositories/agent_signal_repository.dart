import '../entities/agent_signal_entity.dart';

abstract class AgentSignalRepository {
  /// Reads the native payload an agent just sent for [nativeEvent] and
  /// translates it. Returns null when the event has no canonical meaning.
  ///
  /// Throws [UnknownAgentException] when no adapter is registered for [agent].
  Future<AgentSignalEntity?> readSignal({
    required String agent,
    required String nativeEvent,
  });
}
