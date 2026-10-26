import '../entities/agent_capabilities_entity.dart';

abstract class AgentCapabilitiesRepository {
  /// Capabilities of every agent with a registered adapter.
  List<AgentCapabilitiesEntity> readAll();
}
