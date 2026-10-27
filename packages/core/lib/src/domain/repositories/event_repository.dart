import '../entities/agent_event_entity.dart';

abstract class EventRepository {
  Future<void> append(AgentEventEntity event);

  /// Every stored event in file order. Unreadable records are skipped.
  Future<List<AgentEventEntity>> readAll();

  /// Events since [since], reading only the end of the history: for hooks,
  /// which must answer in milliseconds.
  Future<List<AgentEventEntity>> readSince(DateTime since);

  /// Whether anything was ever recorded.
  Future<bool> hasAny();

  /// Every stored event, then each new one as soon as it is appended.
  Stream<AgentEventEntity> watch();
}
