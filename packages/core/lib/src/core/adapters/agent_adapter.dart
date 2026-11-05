import '../../data/data_sources/dtos/native_signal_dto.dart';
import '../../domain/entities/agent_capabilities_entity.dart';

/// The contract every agent adapter implements: the one place that knows an
/// agent's native event names and payload shape.
abstract class AgentAdapter {
  /// The canonical events this adapter can emit. Metrics read it to flag
  /// results computed without this agent.
  AgentCapabilitiesEntity get capabilities;

  /// Translates one native event. Returns null when it has no canonical
  /// meaning. Must read only the fields it needs: never prompt text or code.
  ///
  /// [environment] is the hook process's environment: some agents run other
  /// agents' hooks, and only the environment tells them apart.
  NativeSignalDto? map({
    required String nativeEvent,
    required String payload,
    Map<String, String> environment = const {},
  });

  /// The transcript the session of this [payload] writes, when this agent's
  /// prompts are counted from it rather than from its hooks (its hooks cannot
  /// tell the person's prompts from the agent's own turns); null otherwise.
  String? transcriptOf({
    required String payload,
    Map<String, String> environment = const {},
  });

  /// One transcript line as a prompt the person sent, with the line's own
  /// time; null for every other line. May decode the line, which holds the
  /// message, but must read only who sent it, when, and in which session:
  /// nothing else leaves this method.
  NativeSignalDto? mapTranscriptLine(String line);

  /// What the hook prints so that [agent] shows [message] to the person
  /// directly, without the model; null when this agent has no such way.
  /// Only called for the event where the person submits a prompt.
  String? warningOutput(String message);
}
