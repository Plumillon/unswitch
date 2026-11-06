import 'metric_result_entity.dart';

/// Reference points from published studies, used to put today's numbers in
/// context. They are not limits: none of these studies sets a safe value.
class PaceReference {
  /// After an email or chat alert, people took 11 to 17 minutes on average to
  /// get back to where they were (Iqbal and Horvitz, CHI 2007). 10 minutes is
  /// below both, so the comparison errs towards not flagging.
  static const Duration resumeTime = Duration(minutes: 10);

  /// 3 concurrent sessions was the most common setup among 14 developers
  /// running parallel AI coding agents (Long et al., ParallelPilot, 2026).
  /// It describes what is usual, not what is healthy.
  static const int usualConcurrentSessions = 3;

  /// Below this much active time, a per-hour rate says little.
  static const Duration minimumActiveTime = Duration(minutes: 30);
}

/// How today is going, so far.
class PaceEntity {
  final Duration activeTime;
  final MetricResultEntity<double> switchesPerHour;

  /// Sessions started and not ended, and not silent for long.
  final int openSessions;

  /// Prompts typed today. Shown plainly, like decisions.
  final MetricResultEntity<int> prompts;

  /// Times an agent asked for a decision today. Shown plainly: no study gives
  /// this count a reference point.
  final MetricResultEntity<int> decisions;

  const PaceEntity({
    required this.activeTime,
    required this.switchesPerHour,
    required this.openSessions,
    required this.prompts,
    required this.decisions,
  });

  /// False until [PaceReference.minimumActiveTime] of activity.
  bool get isMeaningful => activeTime >= PaceReference.minimumActiveTime;

  /// Average time between two switches, null without switches.
  Duration? get timeBetweenSwitches {
    final rate = switchesPerHour.value;
    if (rate == null || rate == 0) return null;
    return Duration(seconds: (Duration.secondsPerHour / rate).round());
  }

  /// Whether, on average, each task got less time than it takes to resume one.
  bool get switchingFasterThanResuming {
    final between = timeBetweenSwitches;
    return isMeaningful &&
        between != null &&
        between < PaceReference.resumeTime;
  }

  bool get moreSessionsThanUsual =>
      openSessions > PaceReference.usualConcurrentSessions;
}
