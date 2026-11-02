import '../entities/agent_capabilities_entity.dart';
import '../entities/agent_event_entity.dart';
import '../entities/daily_report_entity.dart';
import '../entities/event_type.dart';
import '../entities/fatigue_entry_entity.dart';
import '../entities/metric_result_entity.dart';
import 'attention_metrics.dart';
import 'session_span.dart';
import 'session_tracker.dart';

/// Computes one local calendar day's report. Shared by the daily report and
/// the live view of today.
class DailyReportBuilder {
  final AttentionMetrics _metrics = const AttentionMetrics();

  const DailyReportBuilder();

  static DateTime dayOf(DateTime timestamp) {
    final local = timestamp.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  DailyReportEntity build(
    DateTime day,
    List<AgentEventEntity> allEvents,
    List<FatigueEntryEntity> fatigue,
    Map<String, AgentCapabilitiesEntity> capabilities, {
    required DateTime now,
  }) {
    final events = allEvents.where((e) => dayOf(e.timestamp) == day).toList();
    final activeAgents = {for (final e in events) e.agent}.toList()..sort();

    final switches = _period(
      events,
      activeAgents,
      capabilities,
      AttentionMetrics.switchesRequirement,
    );
    final latency = _period(
      events,
      activeAgents,
      capabilities,
      AttentionMetrics.latencyRequirement,
    );
    final prompts = _period(
      events,
      activeAgents,
      capabilities,
      AttentionMetrics.promptsRequirement,
    );
    final decisions = _period(
      events,
      activeAgents,
      capabilities,
      AttentionMetrics.decisionsRequirement,
    );
    final finished = _period(
      events,
      activeAgents,
      capabilities,
      AttentionMetrics.finishedRequirement,
    );

    // Open sessions count, not only sessions with events that day: a session
    // waiting on the person still holds their attention.
    final openSpans = [
      for (final span in SessionSpan.openSpansOf(
        allEvents,
        now: now,
        staleAfter: SessionTracker.defaultStaleAfter,
      ))
        ?span.clip(day, DateTime(day.year, day.month, day.day + 1)),
    ];
    final concurrencyAgents = {
      ...activeAgents,
      for (final span in openSpans) span.agent,
    }.toList()..sort();
    final concurrency = _period(
      events,
      concurrencyAgents,
      capabilities,
      AttentionMetrics.concurrencyRequirement,
    );
    final concurrencySpans = openSpans
        .where((s) => !concurrency.excludedAgents.contains(s.agent))
        .toList();

    final switchActiveTime = SessionSpan.activeTimeOf(
      SessionSpan.spansOf(switches.events),
    );
    final switchesByAgent = _metrics.switchesByAgent(switches.events);
    final totalSwitches = switchesByAgent.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );

    return DailyReportEntity(
      day: day,
      activeAgents: activeAgents,
      activeTime: SessionSpan.activeTimeOf(SessionSpan.spansOf(events)),
      switchesPerHour: switches.result(
        _metrics.perHour(totalSwitches, switchActiveTime),
      ),
      responseLatency: latency.result(
        _metrics.latencySummary(_metrics.latencies(latency.events)),
      ),
      concurrentSessions: concurrency.result(
        _metrics.concurrency(concurrencySpans),
      ),
      prompts: prompts.result(
        _metrics.countOf(prompts.events, EventType.humanInput),
      ),
      decisions: decisions.result(
        _metrics.countOf(decisions.events, EventType.agentNeedsInput),
      ),
      finished: finished.result(
        _metrics.countOf(finished.events, EventType.agentDone),
      ),
      fatigue: _fatigueOf(day, fatigue),
      byAgent: [
        for (final agent in activeAgents)
          AgentBreakdownEntity(
            agent: agent,
            switchesPerHour: switches.forAgent(
              agent,
              () => _metrics.perHour(
                switchesByAgent[agent] ?? 0,
                switchActiveTime,
              ),
            ),
            responseLatency: latency.forAgent(
              agent,
              () => _metrics.latencySummary(
                _metrics.latencies(latency.eventsOf(agent)),
              ),
            ),
            concurrentSessions: concurrency.forAgent(
              agent,
              () => _metrics.concurrency(
                concurrencySpans.where((s) => s.agent == agent),
              ),
            ),
            prompts: prompts.forAgent(
              agent,
              () => _metrics.countOf(
                prompts.eventsOf(agent),
                EventType.humanInput,
              ),
            ),
            decisions: decisions.forAgent(
              agent,
              () => _metrics.countOf(
                decisions.eventsOf(agent),
                EventType.agentNeedsInput,
              ),
            ),
            finished: finished.forAgent(
              agent,
              () => _metrics.countOf(
                finished.eventsOf(agent),
                EventType.agentDone,
              ),
            ),
          ),
      ],
    );
  }

  _MetricPeriod _period(
    List<AgentEventEntity> events,
    List<String> activeAgents,
    Map<String, AgentCapabilitiesEntity> capabilities,
    MetricRequirement requirement,
  ) {
    final excluded = [
      for (final agent in activeAgents)
        if (!requirement.isMetBy(capabilities[agent]?.emits ?? const {})) agent,
    ];
    return _MetricPeriod(
      events.where((e) => !excluded.contains(e.agent)).toList(),
      excluded,
    );
  }

  /// The day's last recorded score.
  /// The day's last recorded score, in the order recorded: a correction
  /// (even for a past day) wins over what was there.
  int? _fatigueOf(DateTime day, List<FatigueEntryEntity> entries) {
    int? score;
    for (final entry in entries) {
      if (dayOf(entry.timestamp) == day) score = entry.score;
    }
    return score;
  }
}

/// The events one metric may use, and the active agents it must leave out.
class _MetricPeriod {
  final List<AgentEventEntity> events;
  final List<String> excludedAgents;

  _MetricPeriod(this.events, this.excludedAgents);

  List<AgentEventEntity> eventsOf(String agent) =>
      events.where((e) => e.agent == agent).toList();

  MetricResultEntity<T> result<T>(T? value) => MetricResultEntity(
    value: value,
    quality: excludedAgents.isEmpty
        ? DataQuality.complete
        : DataQuality.partial,
    excludedAgents: excludedAgents,
  );

  MetricResultEntity<T> forAgent<T>(String agent, T? Function() compute) =>
      excludedAgents.contains(agent)
      ? MetricResultEntity(
          value: null,
          quality: DataQuality.partial,
          excludedAgents: [agent],
        )
      : MetricResultEntity.complete(compute());
}
