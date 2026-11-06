import 'load_settings_entity.dart';

enum LoadLevel { steady, stretched, overloaded }

/// Why the level is above steady.
enum LoadSignal { fastSwitching, noBreak, manySessions, veryFastSwitching }

/// The live load indicator over the last window.
class LoadEntity {
  final LoadLevel level;
  final Set<LoadSignal> signals;

  /// False until the person has been active long enough to say anything:
  /// the level is then always steady.
  final bool isMeaningful;
  final Duration observed;
  final int switches;
  final double switchesPerHour;

  /// Prompts the person typed over the window, and their rate. A plain
  /// figure: no study gives it a threshold, so no signal comes from it.
  final int prompts;
  final double promptsPerHour;
  final int openSessions;

  /// The longest gap between the person's prompts over the window; null until
  /// a whole window has been seen.
  final Duration? longestGap;

  /// Time since the person's last prompt in the window, the pause going on
  /// now; null without a prompt in the window.
  final Duration? sinceLastPrompt;

  /// Agents left out of the switch count: they cannot report `human.input`.
  final List<String> excludedAgents;

  /// The rules this was assessed with.
  final LoadSettingsEntity settings;

  const LoadEntity({
    required this.settings,
    required this.level,
    required this.signals,
    required this.isMeaningful,
    required this.observed,
    required this.switches,
    required this.switchesPerHour,
    required this.openSessions,
    this.prompts = 0,
    this.promptsPerHour = 0,
    this.longestGap,
    this.sinceLastPrompt,
    this.excludedAgents = const [],
  });

  /// Average time between switches, null without switches.
  Duration? get timeBetweenSwitches => switchesPerHour == 0
      ? null
      : Duration(seconds: (Duration.secondsPerHour / switchesPerHour).round());
}
