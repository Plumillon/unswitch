import 'package:unswitch_core/unswitch_core.dart';

/// What a load level means and what to do about it, in plain words. Every
/// sentence rests on a study the product already cites (PRODUCT.md, 3b).
class LoadGuideFormatter {
  const LoadGuideFormatter();

  /// [rules]: the person's thresholds, which they can change.
  String meaning(LoadLevel level, LoadSettingsEntity rules) => switch (level) {
    LoadLevel.steady => 'A pace you can keep.',
    LoadLevel.stretched => 'One sign of strain. Worth noticing, not urgent.',
    LoadLevel.overloaded =>
      'Several signs of strain at once, or a switch every '
          '${_every(rules.overloadedSwitchesPerHour)} or less.',
  };

  /// The time between switches at [perHour] switches an hour.
  String _every(int perHour) {
    final seconds = (3600 / perHour).round();
    if (seconds < 120) return '$seconds seconds';
    final minutes = seconds / 60;
    return minutes == minutes.roundToDouble()
        ? '${minutes.round()} minutes'
        : '${minutes.toStringAsFixed(1)} minutes';
  }

  /// The one thing to do now, or null when there is nothing to change.
  String? action(LoadEntity load) {
    if (!load.isMeaningful) return null;
    final signals = load.signals;
    return switch (load.level) {
      LoadLevel.steady => null,
      LoadLevel.overloaded =>
        'Pick one session. The others can wait 10 minutes.',
      LoadLevel.stretched when signals.contains(LoadSignal.fastSwitching) =>
        'Finish one thing before you open another.',
      LoadLevel.stretched when signals.contains(LoadSignal.noBreak) =>
        'Take 5 minutes away from the screen.',
      LoadLevel.stretched when signals.contains(LoadSignal.manySessions) =>
        'Park a session you are not using.',
      LoadLevel.stretched => null,
    };
  }

  /// Why a signal matters, for its "Why?".
  String why(LoadSignal signal) => switch (signal) {
    LoadSignal.fastSwitching || LoadSignal.veryFastSwitching =>
      'Each time you come back to a session, you rebuild where you were. '
          'For programmers that typically takes 10 to 15 minutes (Parnin and '
          'Rugaber 2011). Switching more often than that, you are rarely '
          'fully back in.',
    LoadSignal.noBreak =>
      'Short, frequent breaks suit screen work: 5 to 10 minutes every hour '
          'is better than 20 minutes every 2 hours (UK HSE). Reading an '
          "agent's output counts as a break.",
    LoadSignal.manySessions =>
      'Working memory holds about 4 items at once (Cowan 2001). Each open '
          'session is one more thing to keep in mind.',
  };
}
