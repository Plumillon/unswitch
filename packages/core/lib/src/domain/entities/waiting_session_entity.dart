import 'metric_result_entity.dart';

enum WaitReason { needsInput, done }

/// A session whose agent is waiting on the person.
class WaitingSessionEntity {
  final String sessionKey;
  final String agent;
  final String project;
  final WaitReason reason;

  /// When the latest unanswered `agent.needs_input` or `agent.done` happened.
  final DateTime since;

  const WaitingSessionEntity({
    required this.sessionKey,
    required this.agent,
    required this.project,
    required this.reason,
    required this.since,
  });
}

/// The waiting sessions at [asOf], oldest first. When [quality] is
/// [DataQuality.partial], [excludedAgents] could not be tracked.
class WaitingQueueEntity {
  final List<WaitingSessionEntity> sessions;
  final DataQuality quality;
  final List<String> excludedAgents;
  final DateTime asOf;

  const WaitingQueueEntity({
    required this.sessions,
    required this.quality,
    required this.excludedAgents,
    required this.asOf,
  });
}
