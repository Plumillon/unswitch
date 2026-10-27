import '../../core/adapters/agent_adapter.dart';
import '../../domain/exceptions/agent_exception.dart';
import '../../domain/repositories/agent_reply_repository.dart';
import '../data_sources/stdout_data_source.dart';

class AgentReplyRepositoryImpl implements AgentReplyRepository {
  final StdoutDataSource _stdoutDataSource;
  final List<AgentAdapter> _adapters;

  AgentReplyRepositoryImpl(this._stdoutDataSource, this._adapters);

  @override
  bool canWarn(String agent) => _adapterOf(agent)?.warningOutput('') != null;

  @override
  Future<void> warn(String agent, String message) async {
    final adapter = _adapterOf(agent);
    if (adapter == null) throw UnknownAgentException(agent);
    final output = adapter.warningOutput(message);
    if (output != null) _stdoutDataSource.write(output);
  }

  AgentAdapter? _adapterOf(String agent) => _adapters
      .where((adapter) => adapter.capabilities.agent == agent)
      .firstOrNull;
}
