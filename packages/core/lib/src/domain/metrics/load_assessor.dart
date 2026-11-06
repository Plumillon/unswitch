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
    final typed = inputs.where((e) => e.type == EventType.humanInput);
    final prompts = typed.length;
    final sinceLastPrompt = typed.isEmpty
        ? null
        : now.difference(typed.last.timestamp);
    final promptsPerHour = minutes <= 0 ? 0.0 : prompts * 60 / minutes;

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
        prompts: prompts,
        promptsPerHour: promptsPerHour,
        sinceLastPrompt: sinceLastPrompt,
        openSessions: openSessions,
        excludedAgents: excluded,
      );
    }

    final longestGap = _longestGap(inWindow, observed, now, settings);
    final signals = <LoadSignal>{
      if (perHour > settings.stretchedSwitchesPerHour) LoadSignal.fastSwitching,
      if (perHour >= settings.overloadedSwitchesPerHour)
        LoadSignal.veryFastSwitching,
      if (longestGap != null &&
          longestGap < Duration(minutes: settings.breakMinutes))
        LoadSignal.noBreak,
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
      prompts: prompts,
      promptsPerHour: promptsPerHour,
      sinceLastPrompt: sinceLastPrompt,
      openSessions: openSessions,
      longestGap: longestGap,
      excludedAgents: excluded,
    );
  }

  /// The longest gap between the person's own actions (typed prompts) over a
  /// whole window, null when less than a window has been seen. A gap of
  /// [LoadSettingsEntity.breakMinutes] or more is a break: reading an agent's
  /// output for that long counts.
  Duration? _longestGap(
    List<AgentEventEntity> inWindow,
    Duration observed,
    DateTime now,
    LoadSettingsEntity settings,
  ) {
    final window = Duration(minutes: settings.windowMinutes);
    if (observed < window - const Duration(minutes: 1)) return null;
    final marks = [
      now.subtract(window),
      for (final e in inWindow)
        if (e.type == EventType.humanInput) e.timestamp,
      now,
    ];
    var longest = Duration.zero;
    for (var i = 1; i < marks.length; i++) {
      final gap = marks[i].difference(marks[i - 1]);
      if (gap > longest) longest = gap;
    }
    return longest;
  }
}
