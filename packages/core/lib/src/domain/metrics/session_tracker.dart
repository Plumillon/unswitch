import '../entities/agent_event_entity.dart';
import '../entities/event_type.dart';
import '../entities/metric_result_entity.dart';
import '../entities/waiting_session_entity.dart';

/// Open sessions and which of them wait on the person, folded event by event.
///
/// A session waits after `agent.needs_input` or `agent.done`, until the next
/// `human.input`, `agent.working` or `session.start` in it, and is forgotten
/// at `session.end`.
/// A session silent for longer than [staleAfter] is ignored: its agent most
/// likely exited without reporting `session.end`.
class SessionTracker {
  static const Duration defaultStaleAfter = Duration(hours: 12);

  /// Waits can only be tracked for an agent that reports both the prompt and
  /// the person's answer.
  static const requirement = MetricRequirement(
    all: {EventType.humanInput},
    any: {EventType.agentNeedsInput, EventType.agentDone},
  );

  final Duration staleAfter;
  final Map<String, _Session> _sessions = {};

  SessionTracker({this.staleAfter = defaultStaleAfter});

  void add(AgentEventEntity event) {
    final session = _sessions.putIfAbsent(
      event.sessionKey,
      () => _Session(event.agent, event.project, event.timestamp),
    );
    // Hooks run asynchronously and can land slightly out of order.
    if (event.timestamp.isBefore(session.lastSeen)) return;
    session.lastSeen = event.timestamp;

    switch (event.type) {
      case EventType.agentNeedsInput:
        session.wait = (WaitReason.needsInput, event.timestamp);
      case EventType.agentDone:
        session.wait = (WaitReason.done, event.timestamp);
      case EventType.humanInput ||
          EventType.sessionStart ||
          EventType.agentWorking:
        session.wait = null;
      case EventType.sessionEnd:
        _sessions.remove(event.sessionKey);
    }
  }

  /// Waiting sessions of [trackedAgents] at [now], oldest first.
  List<WaitingSessionEntity> waitingAt(
    DateTime now,
    Set<String> trackedAgents,
  ) {
    final cutoff = now.subtract(staleAfter);
    return [
      for (final MapEntry(key: key, value: session) in _sessions.entries)
        if (session.wait case (final reason, final since)
            when trackedAgents.contains(session.agent) && since.isAfter(cutoff))
          WaitingSessionEntity(
            sessionKey: key,
            agent: session.agent,
            project: session.project,
            reason: reason,
            since: since,
          ),
    ]..sort((a, b) => a.since.compareTo(b.since));
  }

  /// Sessions neither ended nor stale at [now].
  int openSessionsAt(DateTime now) {
    final cutoff = now.subtract(staleAfter);
    return _sessions.values.where((s) => s.lastSeen.isAfter(cutoff)).length;
  }

  /// Agents with a session that is neither ended nor stale at [now].
  Set<String> activeAgentsAt(DateTime now) {
    final cutoff = now.subtract(staleAfter);
    return {
      for (final session in _sessions.values)
        if (session.lastSeen.isAfter(cutoff)) session.agent,
    };
  }
}

class _Session {
  final String agent;
  final String project;
  DateTime lastSeen;
  (WaitReason, DateTime)? wait;

  _Session(this.agent, this.project, this.lastSeen);
}
