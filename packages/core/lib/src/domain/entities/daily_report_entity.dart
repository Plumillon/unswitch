import 'metric_result_entity.dart';

class AgentBreakdownEntity {
  final String agent;
  final MetricResultEntity<double> switchesPerHour;
  final MetricResultEntity<LatencyEntity> responseLatency;
  final MetricResultEntity<ConcurrencyEntity> concurrentSessions;
  final MetricResultEntity<int> prompts;
  final MetricResultEntity<int> decisions;
  final MetricResultEntity<int> finished;

  const AgentBreakdownEntity({
    required this.agent,
    required this.switchesPerHour,
    required this.responseLatency,
    required this.concurrentSessions,
    required this.prompts,
    required this.decisions,
    required this.finished,
  });
}

class DailyReportEntity {
  /// Local calendar day, at midnight.
  final DateTime day;
  final List<String> activeAgents;
  final Duration activeTime;
  final MetricResultEntity<double> switchesPerHour;
  final MetricResultEntity<LatencyEntity> responseLatency;
  final MetricResultEntity<ConcurrencyEntity> concurrentSessions;

  /// Prompts the person typed (`human.input`): never the agents' own turns.
  final MetricResultEntity<int> prompts;

  /// Times an agent asked for a decision (`agent.needs_input`).
  final MetricResultEntity<int> decisions;

  /// Times an agent finished its turn (`agent.done`).
  final MetricResultEntity<int> finished;
  final int? fatigue;
  final List<AgentBreakdownEntity> byAgent;

  const DailyReportEntity({
    required this.day,
    required this.activeAgents,
    required this.activeTime,
    required this.switchesPerHour,
    required this.responseLatency,
    required this.concurrentSessions,
    required this.prompts,
    required this.decisions,
    required this.finished,
    required this.fatigue,
    required this.byAgent,
  });
}
