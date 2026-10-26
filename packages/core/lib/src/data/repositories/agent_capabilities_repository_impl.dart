import '../../core/adapters/agent_adapter.dart';
import '../../domain/entities/agent_capabilities_entity.dart';
import '../../domain/repositories/agent_capabilities_repository.dart';

class AgentCapabilitiesRepositoryImpl implements AgentCapabilitiesRepository {
  final List<AgentAdapter> _adapters;

  AgentCapabilitiesRepositoryImpl(this._adapters);

  @override
  List<AgentCapabilitiesEntity> readAll() =>
      _adapters.map((adapter) => adapter.capabilities).toList();
}
