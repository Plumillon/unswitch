import '../../core/adapters/agent_adapter.dart';
import '../../domain/entities/agent_signal_entity.dart';
import '../../domain/exceptions/agent_exception.dart';
import '../../domain/repositories/agent_signal_repository.dart';
import '../data_sources/mappers/agent_signal_mapper.dart';
import '../data_sources/stdin_data_source.dart';
import '../data_sources/transcript_data_source.dart';

class AgentSignalRepositoryImpl implements AgentSignalRepository {
  final StdinDataSource _stdinDataSource;
  final TranscriptDataSource? _transcriptDataSource;
  final List<AgentAdapter> _adapters;
  final AgentSignalMapper _agentSignalMapper;
  final Map<String, String> _environment;

  AgentSignalRepositoryImpl(
    this._stdinDataSource,
    this._transcriptDataSource,
    this._adapters,
    this._agentSignalMapper, [
    this._environment = const {},
  ]);

  @override
  Future<({AgentSignalEntity? hook, List<AgentSignalEntity> fromTranscript})>
  readSignals({required String agent, required String nativeEvent}) async {
    final adapter = _adapters
        .where((adapter) => adapter.capabilities.agent == agent)
        .firstOrNull;
    if (adapter == null) throw UnknownAgentException(agent);

    final payload = await _stdinDataSource.readAll();
    final hook = adapter.map(
      nativeEvent: nativeEvent,
      payload: payload,
      environment: _environment,
    );
    final transcript = adapter.transcriptOf(
      payload: payload,
      environment: _environment,
    );
    final lines = transcript == null
        ? const <String>[]
        : _transcriptDataSource?.readNewLines(transcript) ?? const <String>[];
    return (
      hook: hook == null ? null : _agentSignalMapper.mapFrom(hook),
      fromTranscript: [
        for (final line in lines)
          if (adapter.mapTranscriptLine(line) case final signal?)
            _agentSignalMapper.mapFrom(signal),
      ],
    );
  }
}
