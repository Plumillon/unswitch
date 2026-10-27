/// The contract an adapter implements to make its agent call Unswitch: where
/// the agent's configuration lives, and how Unswitch's hooks are written into
/// it and removed from it. Pure: reading and writing files is not its job.
abstract class AgentConnector {
  String get agent;

  /// The agent's configuration files on this machine, from its default
  /// location and the [environment], plus one per folder in [extraFolders].
  List<String> configurationFiles(
    Map<String, String> environment, {
    List<String> extraFolders = const [],
  });

  bool isConnected(Map<String, Object?> configuration);

  /// [configuration] with Unswitch's hooks, calling [ingestCommand]. Replaces
  /// Unswitch's previous hooks and keeps everything else.
  Map<String, Object?> connected(
    Map<String, Object?> configuration, {
    required String ingestCommand,
  });

  /// [configuration] without Unswitch's hooks, everything else kept.
  Map<String, Object?> disconnected(Map<String, Object?> configuration);
}
