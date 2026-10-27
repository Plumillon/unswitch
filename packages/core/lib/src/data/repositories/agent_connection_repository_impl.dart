import 'dart:io';

import '../../core/adapters/agent_connector.dart';
import '../../domain/entities/agent_connection_entity.dart';
import '../../domain/exceptions/connection_exception.dart';
import '../../domain/repositories/agent_connection_repository.dart';
import '../data_sources/config_file_data_source.dart';

class AgentConnectionRepositoryImpl implements AgentConnectionRepository {
  final ConfigFileDataSource _configFileDataSource;
  final List<AgentConnector> _connectors;
  final Map<String, String> _environment;

  AgentConnectionRepositoryImpl(
    this._configFileDataSource,
    this._connectors,
    this._environment,
  );

  @override
  List<AgentConnectionEntity> readAll({
    List<String> extraLocations = const [],
  }) => [
    for (final connector in _connectors)
      for (final file in connector.configurationFiles(
        _environment,
        extraFolders: extraLocations,
      ))
        // An agent never set up on this machine has no folder: never create one.
        if (_configFileDataSource.folderExists(file))
          AgentConnectionEntity(
            agent: connector.agent,
            location: file,
            connected: _isConnected(connector, file),
          ),
  ];

  @override
  AgentConnectionEntity connect(
    AgentConnectionEntity connection, {
    required String ingestCommand,
  }) {
    final connector = _connectorOf(connection);
    _configFileDataSource.write(
      connection.location,
      connector.connected(
        _read(connection.location) ?? {},
        ingestCommand: ingestCommand,
      ),
    );
    return _statusOf(connection, connector);
  }

  @override
  AgentConnectionEntity disconnect(AgentConnectionEntity connection) {
    final connector = _connectorOf(connection);
    final configuration = _read(connection.location);
    if (configuration != null) {
      _configFileDataSource.write(
        connection.location,
        connector.disconnected(configuration),
      );
    }
    return _statusOf(connection, connector);
  }

  AgentConnector _connectorOf(AgentConnectionEntity connection) =>
      _connectors.firstWhere((c) => c.agent == connection.agent);

  AgentConnectionEntity _statusOf(
    AgentConnectionEntity connection,
    AgentConnector connector,
  ) => AgentConnectionEntity(
    agent: connection.agent,
    location: connection.location,
    connected: _isConnected(connector, connection.location),
  );

  bool _isConnected(AgentConnector connector, String file) {
    try {
      final configuration = _configFileDataSource.read(file);
      return configuration != null && connector.isConnected(configuration);
    } on Exception {
      return false;
    }
  }

  Map<String, Object?>? _read(String location) {
    try {
      return _configFileDataSource.read(location);
    } on FormatException {
      throw UnreadableConfigurationConnectionException(location);
    } on FileSystemException {
      throw UnreadableConfigurationConnectionException(location);
    }
  }
}
