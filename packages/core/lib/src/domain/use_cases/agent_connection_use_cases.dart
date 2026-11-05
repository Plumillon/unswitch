import '../entities/agent_connection_entity.dart';
import '../repositories/event_repository.dart';
import '../repositories/agent_connection_repository.dart';
import 'use_case.dart';

class ConnectAgentsInput {
  /// Absolute path of the `unswitch` executable the agents will call.
  final String ingestCommand;
  final List<String> extraLocations;

  /// Keeps an existing setup current without asking again: connects nothing
  /// unless at least one location is already connected, and leaves working
  /// connections exactly as they are (it only connects new locations and
  /// repairs hooks whose executable is gone).
  final bool onlyWhenAlreadyConnected;

  const ConnectAgentsInput({
    required this.ingestCommand,
    this.extraLocations = const [],
    this.onlyWhenAlreadyConnected = false,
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
  }) async {
    _agentConnectionRepository.remember(param.extraLocations);
    final connections = _agentConnectionRepository.readAll(
      extraLocations: param.extraLocations,
    );
    if (param.onlyWhenAlreadyConnected &&
        !connections.any((c) => c.connected)) {
      return connections;
    }
    return [
      for (final connection in connections)
        _tryConnect(
          connection,
          param.ingestCommand,
          keepWorkingCommand: param.onlyWhenAlreadyConnected,
        ),
    ];
  }

  AgentConnectionEntity _tryConnect(
    AgentConnectionEntity connection,
    String ingestCommand, {
    required bool keepWorkingCommand,
  }) {
    try {
      return _agentConnectionRepository.connect(
        connection,
        ingestCommand: ingestCommand,
        keepWorkingCommand: keepWorkingCommand,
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

/// True for a first launch: nothing connected and nothing ever recorded, so
/// the person has not set Unswitch up yet (rather than turned it off).
class NeedsSetupUseCase extends FutureUseCase<void, bool> {
  final AgentConnectionRepository _agentConnectionRepository;
  final EventRepository _eventRepository;

  NeedsSetupUseCase(
    super._logger,
    this._agentConnectionRepository,
    this._eventRepository,
  );

  @override
  Future<bool> call({required void param}) async {
    // Also with no agent found yet: the onboarding says so, rather than
    // the app showing nothing at all on its first launch.
    final connections = _agentConnectionRepository.readAll();
    return !connections.any((c) => c.connected) &&
        !await _eventRepository.hasAny();
  }
}

/// Stops remembering a folder the person added: disconnects it first.
class ForgetConfigurationFolderUseCase
    extends FutureUseCase<String, List<AgentConnectionEntity>> {
  final AgentConnectionRepository _agentConnectionRepository;

  ForgetConfigurationFolderUseCase(
    super._logger,
    this._agentConnectionRepository,
  );

  @override
  Future<List<AgentConnectionEntity>> call({required String param}) async {
    for (final connection in _agentConnectionRepository.readAll()) {
      if (connection.connected && connection.location.startsWith('$param/')) {
        _agentConnectionRepository.disconnect(connection);
      }
    }
    _agentConnectionRepository.forget(param);
    return _agentConnectionRepository.readAll();
  }
}
