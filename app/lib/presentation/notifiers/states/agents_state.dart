import 'package:unswitch_core/unswitch_core.dart';

class AgentsState {
  final List<AgentConnectionEntity> connections;

  /// Null when no `unswitch` executable was found to point hooks at.
  final String? ingestCommand;
  final bool busy;

  const AgentsState({
    this.connections = const [],
    this.ingestCommand,
    this.busy = false,
  });

  AgentsState copyWith({
    List<AgentConnectionEntity>? connections,
    bool? busy,
  }) => AgentsState(
    connections: connections ?? this.connections,
    ingestCommand: ingestCommand,
    busy: busy ?? this.busy,
  );
}
