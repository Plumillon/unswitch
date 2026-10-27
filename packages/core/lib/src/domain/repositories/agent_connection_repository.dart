import '../entities/agent_connection_entity.dart';

abstract class AgentConnectionRepository {
  /// Every configuration location of every known agent: their defaults on
  /// this machine plus [extraLocations], which name configuration folders.
  /// Only locations whose folder exists: an agent not set up here is skipped.
  List<AgentConnectionEntity> readAll({List<String> extraLocations = const []});

  /// Makes the agent at [location] call [ingestCommand] for its events.
  /// Idempotent: connecting again replaces Unswitch's previous hooks.
  ///
  /// Throws [UnreadableConfigurationConnectionException] when the existing
  /// configuration cannot be read.
  AgentConnectionEntity connect(
    AgentConnectionEntity connection, {
    required String ingestCommand,
  });

  /// Removes Unswitch's hooks only; everything else stays as it was.
  AgentConnectionEntity disconnect(AgentConnectionEntity connection);
}
