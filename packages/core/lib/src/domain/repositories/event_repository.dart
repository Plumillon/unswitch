import '../entities/agent_event_entity.dart';

abstract class EventRepository {
  Future<void> append(AgentEventEntity event);

  /// Every stored event in file order. Unreadable records are skipped.
  Future<List<AgentEventEntity>> readAll();

  /// Every stored event, then each new one as soon as it is appended.
  Stream<AgentEventEntity> watch();
}
