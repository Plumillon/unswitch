import '../../domain/entities/agent_event_entity.dart';
import '../../domain/repositories/event_repository.dart';
import '../data_sources/file_data_source.dart';
import '../data_sources/mappers/agent_event_mapper.dart';

class EventRepositoryImpl implements EventRepository {
  static const String fileName = 'events.jsonl';

  final FileDataSource _fileDataSource;
  final AgentEventMapper _agentEventMapper;

  EventRepositoryImpl(this._fileDataSource, this._agentEventMapper);

  @override
  Future<void> append(AgentEventEntity event) async =>
      _fileDataSource.appendLine(fileName, _agentEventMapper.mapTo(event));

  @override
  Future<List<AgentEventEntity>> readAll() async => [
    for (final line in _fileDataSource.readLines(fileName)) ?_tryMap(line),
  ];

  /// Reads backwards and stops at the first event older than [since]. Hooks
  /// can land slightly out of order, so it reads a minute past that.
  @override
  Future<List<AgentEventEntity>> readSince(DateTime since) async {
    final margin = since.subtract(const Duration(minutes: 1));
    final events = <AgentEventEntity>[];
    for (final line in _fileDataSource.readLinesBackward(fileName)) {
      final event = _tryMap(line);
      if (event == null) continue;
      if (event.timestamp.isBefore(margin)) break;
      if (!event.timestamp.isBefore(since)) events.add(event);
    }
    return events.reversed.toList();
  }

  @override
  Future<bool> hasAny() async =>
      _fileDataSource.readLinesBackward(fileName).isNotEmpty;

  @override
  Stream<AgentEventEntity> watch() => _fileDataSource
      .watchLines(fileName)
      .map(_tryMap)
      .where((event) => event != null)
      .cast<AgentEventEntity>();

  AgentEventEntity? _tryMap(String line) {
    try {
      return _agentEventMapper.mapFrom(line);
    } on FormatException {
      return null;
    }
  }
}
