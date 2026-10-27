import '../entities/agent_event_entity.dart';
import '../entities/event_type.dart';
import '../entities/load_entity.dart';
import '../entities/load_settings_entity.dart';
import 'attention_metrics.dart';
import 'session_tracker.dart';

/// The live load rule, decided with the person on 2026-10-27:
///
/// - stretched: more than [LoadSettingsEntity.stretchedSwitchesPerHour]
///   switches an hour, no break in the whole window, or more than
///   [LoadSettingsEntity.maxOpenSessions] sessions open;
/// - overloaded: at least [LoadSettingsEntity.overloadedSwitchesPerHour]
///   switches an hour, or two stretched signals at once;
/// - nothing before [LoadSettingsEntity.minimumActiveMinutes] of activity.
class LoadAssessor {
  final AttentionMetrics _metrics = const AttentionMetrics();

  const LoadAssessor();

  /// [events] may hold more than the window: open sessions need the last
  /// [SessionTracker.defaultStaleAfter]. [switchingAgents] are the agents that
  /// report `human.input`; the others are left out of the switch count.
  LoadEntity assess(
    Iterable<AgentEventEntity> events, {
    required DateTime now,
    required LoadSettingsEntity settings,
    required Set<String> switchingAgents,
  }) {
    final sorted = events.toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final tracker = SessionTracker();
    sorted.forEach(tracker.add);
    final openSessions = tracker.openSessionsAt(now);

    final windowStart = now.subtract(Duration(minutes: settings.windowMinutes));
    final inWindow = sorted
        .where(
          (e) =>
              !e.timestamp.isBefore(windowStart) && !e.timestamp.isAfter(now),
        )
        .toList();
    final excluded = {
      for (final e in inWindow)
        if (!switchingAgents.contains(e.agent)) e.agent,
    }.toList()..sort();

    if (inWindow.isEmpty) {
      return LoadEntity(
        settings: settings,
        level: LoadLevel.steady,
        signals: const {},
        isMeaningful: false,
        observed: Duration.zero,
        switches: 0,
        switchesPerHour: 0,
        openSessions: openSessions,
        excludedAgents: excluded,
      );
    }

    final observed = now.difference(inWindow.first.timestamp);
    final inputs = inWindow
        .where((e) => switchingAgents.contains(e.agent))
        .toList();
    final switches = _metrics
        .switchesByAgent(inputs)
        .values
        .fold<int>(0, (sum, count) => sum + count);
    final minutes = observed.inSeconds / Duration.secondsPerMinute;
    final perHour = minutes <= 0 ? 0.0 : switches * 60 / minutes;

    final meaningful =
        observed >= Duration(minutes: settings.minimumActiveMinutes);
    if (!meaningful) {
      return LoadEntity(
        settings: settings,
        level: LoadLevel.steady,
        signals: const {},
        isMeaningful: false,
        observed: observed,
        switches: switches,
        switchesPerHour: perHour,
        openSessions: openSessions,
        excludedAgents: excluded,
      );
    }

    final signals = <LoadSignal>{
      if (perHour > settings.stretchedSwitchesPerHour) LoadSignal.fastSwitching,
      if (perHour >= settings.overloadedSwitchesPerHour)
        LoadSignal.veryFastSwitching,
      if (_noBreak(inWindow, observed, now, settings)) LoadSignal.noBreak,
      if (openSessions > settings.maxOpenSessions) LoadSignal.manySessions,
    };
    final stretchedCount = signals
        .where((s) => s != LoadSignal.veryFastSwitching)
        .length;
    final level =
        signals.contains(LoadSignal.veryFastSwitching) || stretchedCount >= 2
        ? LoadLevel.overloaded
        : stretchedCount == 1
        ? LoadLevel.stretched
        : LoadLevel.steady;

    return LoadEntity(
      settings: settings,
      level: level,
      signals: signals,
      isMeaningful: true,
      observed: observed,
      switches: switches,
      switchesPerHour: perHour,
      openSessions: openSessions,
      excludedAgents: excluded,
    );
  }

  /// No gap of [LoadSettingsEntity.breakMinutes] between the person's own
  /// actions over a whole window. A gap means no prompt typed: reading an
  /// agent's output for that long counts as a break.
  bool _noBreak(
    List<AgentEventEntity> inWindow,
    Duration observed,
    DateTime now,
    LoadSettingsEntity settings,
  ) {
    final window = Duration(minutes: settings.windowMinutes);
    // Less than a full window seen: it cannot say "no break in the window".
    if (observed < window - const Duration(minutes: 1)) return false;
    final gap = Duration(minutes: settings.breakMinutes);
    final marks = [
      now.subtract(window),
      for (final e in inWindow)
        if (e.type == EventType.humanInput) e.timestamp,
      now,
    ];
    for (var i = 1; i < marks.length; i++) {
      if (marks[i].difference(marks[i - 1]) >= gap) return false;
    }
    return true;
  }
}
