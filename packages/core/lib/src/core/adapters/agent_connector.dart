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

  /// Folder patterns where launchers keep extra configurations of this agent
  /// (one per profile). A `*` matches one whole path segment.
  List<String> searchPatterns(Map<String, String> environment);

  /// Names, any of which marks a folder as this agent's configuration.
  List<String> get folderMarkers;

  /// The configuration file inside one of this agent's configuration folders.
  String configurationFileIn(String folder);

  bool isConnected(Map<String, Object?> configuration);

  /// The `unswitch` executable Unswitch's hooks call in [configuration], or
  /// null when not connected.
  String? ingestCommandOf(Map<String, Object?> configuration);

  /// [configuration] with Unswitch's hooks, calling [ingestCommand]. Replaces
  /// Unswitch's previous hooks and keeps everything else.
  Map<String, Object?> connected(
    Map<String, Object?> configuration, {
    required String ingestCommand,
  });

  /// [configuration] without Unswitch's hooks, everything else kept.
  Map<String, Object?> disconnected(Map<String, Object?> configuration);
}
