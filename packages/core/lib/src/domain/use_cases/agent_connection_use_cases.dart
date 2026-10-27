import '../entities/agent_connection_entity.dart';
import '../repositories/agent_connection_repository.dart';
import 'use_case.dart';

class ConnectAgentsInput {
  /// Absolute path of the `unswitch` executable the agents will call.
  final String ingestCommand;
  final List<String> extraLocations;

  const ConnectAgentsInput({
    required this.ingestCommand,
    this.extraLocations = const [],
  });
}

/// Connects every agent at every known location. Locations that cannot be
/// read are reported as not connected, and the others still connect.
class ConnectAgentsUseCase
    extends FutureUseCase<ConnectAgentsInput, List<AgentConnectionEntity>> {
  final AgentConnectionRepository _agentConnectionRepository;

  ConnectAgentsUseCase(super._logger, this._agentConnectionRepository);

  @override
  Future<List<AgentConnectionEntity>> call({
    required ConnectAgentsInput param,
  }) async => [
    for (final connection in _agentConnectionRepository.readAll(
      extraLocations: param.extraLocations,
    ))
      _tryConnect(connection, param.ingestCommand),
  ];

  AgentConnectionEntity _tryConnect(
    AgentConnectionEntity connection,
    String ingestCommand,
  ) {
    try {
      return _agentConnectionRepository.connect(
        connection,
        ingestCommand: ingestCommand,
      );
    } on Exception {
      return connection;
    }
  }
}

class DisconnectAgentsUseCase
    extends FutureUseCase<List<String>, List<AgentConnectionEntity>> {
  final AgentConnectionRepository _agentConnectionRepository;

  DisconnectAgentsUseCase(super._logger, this._agentConnectionRepository);

  /// [param] names extra configuration folders.
  @override
  Future<List<AgentConnectionEntity>> call({
    required List<String> param,
  }) async => [
    for (final connection in _agentConnectionRepository.readAll(
      extraLocations: param,
    ))
      if (connection.connected)
        _agentConnectionRepository.disconnect(connection)
      else
        connection,
  ];
}

class GetAgentConnectionsUseCase
    extends FutureUseCase<List<String>, List<AgentConnectionEntity>> {
  final AgentConnectionRepository _agentConnectionRepository;

  GetAgentConnectionsUseCase(super._logger, this._agentConnectionRepository);

  /// [param] names extra configuration folders.
  @override
  Future<List<AgentConnectionEntity>> call({
    required List<String> param,
  }) async => _agentConnectionRepository.readAll(extraLocations: param);
}
