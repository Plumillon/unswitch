import '../entities/agent_event_entity.dart';
import '../entities/event_type.dart';
import '../entities/metric_result_entity.dart';
import 'session_span.dart';

/// Pure attention metrics over one period's events. Callers pass only the
/// events of agents that meet each metric's [MetricRequirement].
class AttentionMetrics {
  static const switchesRequirement = MetricRequirement(
    all: {EventType.humanInput},
  );
  static const latencyRequirement = MetricRequirement(
    all: {EventType.humanInput},
    any: {EventType.agentNeedsInput, EventType.agentDone},
  );
  static const concurrencyRequirement = MetricRequirement(
    all: {EventType.sessionStart, EventType.sessionEnd},
  );

  static const promptsRequirement = MetricRequirement(
    all: {EventType.humanInput},
  );
  static const decisionsRequirement = MetricRequirement(
    all: {EventType.agentNeedsInput},
  );
  static const finishedRequirement = MetricRequirement(
    all: {EventType.agentDone},
  );

  const AttentionMetrics();

  /// How many prompts the person typed (`human.input`), times an agent asked
  /// for a decision (`agent.needs_input`) or finished its turn
  /// (`agent.done`), depending on [type].
  int countOf(Iterable<AgentEventEntity> events, EventType type) =>
      events.where((e) => e.type == type).length;

  /// `human.input` events whose session differs from the previous `human.input`,
  /// keyed by the agent of the session switched to.
  Map<String, int> switchesByAgent(Iterable<AgentEventEntity> events) {
    final inputs = _sorted(events.where((e) => e.type == EventType.humanInput));
    final switches = <String, int>{};
    String? previousSession;
    for (final input in inputs) {
      if (previousSession != null && input.sessionKey != previousSession) {
        switches[input.agent] = (switches[input.agent] ?? 0) + 1;
      }
      previousSession = input.sessionKey;
    }
    return switches;
  }

  double? perHour(int count, Duration activeTime) {
    if (activeTime == Duration.zero) return null;
    return count / (activeTime.inSeconds / Duration.secondsPerHour);
  }

  /// For each `agent.needs_input` or `agent.done`, the time until the next
  /// `human.input` in the same session. A decision can also be answered
  /// outside a prompt: then it ends at the next `agent.working`. Prompts never
  /// answered are left out.
  List<Duration> latencies(Iterable<AgentEventEntity> events) {
    final bySession = <String, List<AgentEventEntity>>{};
    for (final event in events) {
      bySession.putIfAbsent(event.sessionKey, () => []).add(event);
    }
    final latencies = <Duration>[];
    for (final sessionEvents in bySession.values) {
      final decisions = <DateTime>[];
      final finished = <DateTime>[];
      for (final event in _sorted(sessionEvents)) {
        switch (event.type) {
          case EventType.agentNeedsInput:
            decisions.add(event.timestamp);
          case EventType.agentDone:
            finished.add(event.timestamp);
          case EventType.agentWorking:
            latencies.addAll(decisions.map(event.timestamp.difference));
            decisions.clear();
          case EventType.humanInput:
            latencies
              ..addAll(decisions.map(event.timestamp.difference))
              ..addAll(finished.map(event.timestamp.difference));
            decisions.clear();
            finished.clear();
          case EventType.sessionStart || EventType.sessionEnd:
            break;
        }
      }
    }
    return latencies;
  }

  LatencyEntity? latencySummary(List<Duration> latencies) {
    if (latencies.isEmpty) return null;
    final sorted = [...latencies]..sort();
    return LatencyEntity(
      median: _nearestRank(sorted, 0.5),
      p90: _nearestRank(sorted, 0.9),
      samples: sorted.length,
    );
  }

  /// Sessions open in the same 10-minute window: the maximum, and the average
  /// over windows with at least one open session.
  ConcurrencyEntity? concurrency(Iterable<SessionSpan> spans) {
    final counts = <int, int>{};
    for (final span in spans) {
      for (final window in span.windows) {
        counts[window] = (counts[window] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return null;
    final total = counts.values.fold<int>(0, (sum, count) => sum + count);
    return ConcurrencyEntity(
      max: counts.values.reduce((a, b) => a > b ? a : b),
      average: total / counts.length,
    );
  }

  /// Nearest-rank percentile: the smallest value with at least [p] of the
  /// values at or below it.
  Duration _nearestRank(List<Duration> sorted, double p) {
    final rank = (p * sorted.length).ceil();
    return sorted[(rank < 1 ? 1 : rank) - 1];
  }

  List<AgentEventEntity> _sorted(Iterable<AgentEventEntity> events) =>
      events.toList()..sort((a, b) => a.timestamp.compareTo(b.timestamp));
}
