import 'dart:convert';
import 'dart:io';

import '../../core/adapters/agent_connector.dart';
import '../../domain/entities/agent_connection_entity.dart';
import '../../domain/exceptions/connection_exception.dart';
import '../../domain/repositories/agent_connection_repository.dart';
import '../data_sources/config_file_data_source.dart';
import '../data_sources/file_data_source.dart';
import '../data_sources/mappers/connection_folders_mapper.dart';

class AgentConnectionRepositoryImpl implements AgentConnectionRepository {
  static const String foldersFileName = 'connections.json';

  final ConfigFileDataSource _configFileDataSource;
  final List<AgentConnector> _connectors;
  final Map<String, String> _environment;
  final FileDataSource? _fileDataSource;
  final ConnectionFoldersMapper _connectionFoldersMapper;

  /// [_fileDataSource] is the Unswitch data folder, where remembered folders
  /// are kept; without it nothing is remembered.
  AgentConnectionRepositoryImpl(
    this._configFileDataSource,
    this._connectors,
    this._environment, [
    this._fileDataSource,
    this._connectionFoldersMapper = const ConnectionFoldersMapper(),
  ]);

  List<String> _remembered() {
    final text = _fileDataSource?.readText(foldersFileName);
    if (text == null) return const [];
    try {
      return _connectionFoldersMapper.mapFrom(text);
    } on FormatException {
      return const [];
    }
  }

  @override
  void remember(List<String> folders) {
    final source = _fileDataSource;
    if (source == null || folders.isEmpty) return;
    final all = {..._remembered(), ...folders}.toList();
    source.writeText(foldersFileName, _connectionFoldersMapper.mapTo(all));
  }

  @override
  void forget(String folder) {
    final source = _fileDataSource;
    if (source == null) return;
    final all = _remembered().where((f) => f != folder).toList();
    source.writeText(foldersFileName, _connectionFoldersMapper.mapTo(all));
  }

  /// Default locations, the environment, extra folders, and every folder a
  /// launcher keeps for this agent ([AgentConnector.searchPatterns]) that
  /// holds one of the agent's markers. Only existing folders.
  @override
  List<AgentConnectionEntity> readAll({
    List<String> extraLocations = const [],
  }) => [
    for (final connector in _connectors)
      for (final file in {
        ...connector.configurationFiles(
          _environment,
          extraFolders: [..._remembered(), ...extraLocations],
        ),
        for (final search in connector.searchPatterns(_environment))
          for (final folder in _configFileDataSource.expandFolders(
            search.pattern,
          ))
            if (_configFileDataSource.containsAny(folder, search.markers))
              connector.configurationFileIn(folder),
      }.map(_configFileDataSource.resolve).toSet())
        // An agent never set up on this machine has no folder: never create one.
        if (_configFileDataSource.folderExists(file))
          _statusOf(
            AgentConnectionEntity(
              agent: connector.agent,
              location: file,
              connected: false,
            ),
            connector,
          ),
  ];

  @override
  AgentConnectionEntity connect(
    AgentConnectionEntity connection, {
    required String ingestCommand,
    bool keepWorkingCommand = false,
  }) {
    final connector = _connectorOf(connection);
    final current = _read(connection.location);
    final existing = current == null
        ? null
        : connector.ingestCommandOf(current);
    if (keepWorkingCommand &&
        existing != null &&
        _configFileDataSource.fileExists(existing)) {
      return _statusOf(connection, connector);
    }
    final updated = connector.connected(
      current ?? {},
      ingestCommand: ingestCommand,
    );
    // Unchanged: no write, so reconnecting often is free.
    if (current == null || jsonEncode(current) != jsonEncode(updated)) {
      _configFileDataSource.write(connection.location, updated);
    }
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
  ) {
    Map<String, Object?>? configuration;
    try {
      configuration = _configFileDataSource.read(connection.location);
    } on Exception {
      configuration = null;
    }
    final connected =
        configuration != null && connector.isConnected(configuration);
    return AgentConnectionEntity(
      agent: connection.agent,
      location: connection.location,
      connected: connected,
      ingestCommand: connected
          ? connector.ingestCommandOf(configuration)
          : null,
      nextStep: connected ? connector.afterConnecting : null,
    );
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
