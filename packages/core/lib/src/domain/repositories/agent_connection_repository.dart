import '../entities/agent_connection_entity.dart';

abstract class AgentConnectionRepository {
  /// Every configuration location of every known agent: their defaults on
  /// this machine, the folders found where launchers keep profiles, the
  /// folders the person added ([remember]), plus [extraLocations].
  /// Only locations whose folder exists: an agent not set up here is skipped.
  List<AgentConnectionEntity> readAll({List<String> extraLocations = const []});

  /// Makes the agent at [location] call [ingestCommand] for its events.
  /// Idempotent: connecting again replaces Unswitch's previous hooks.
  ///
  /// Throws [UnreadableConfigurationConnectionException] when the existing
  /// configuration cannot be read.
  ///
  /// With [keepWorkingCommand], an already connected location whose hooks
  /// call an existing executable is left untouched: repair, never move.
  AgentConnectionEntity connect(
    AgentConnectionEntity connection, {
    required String ingestCommand,
    bool keepWorkingCommand = false,
  });

  /// Remembers configuration folders the person named, so they stay connected
  /// and are kept current like the ones found by search.
  void remember(List<String> folders);

  void forget(String folder);

  /// Removes Unswitch's hooks only; everything else stays as it was.
  AgentConnectionEntity disconnect(AgentConnectionEntity connection);
}
