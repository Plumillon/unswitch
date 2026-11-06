import 'package:unswitch_core/unswitch_core.dart';

/// What the gauge shows: nothing yet, or one of the three levels.
enum LevelState { early, calm, busy, overloaded }

/// A figure's verdict next to its number: past its limit, within it, or
/// nothing to say yet.
enum FigureHint { high, ok, none }

/// A figure drawn as a line from 0 to [max], filled up to [value], with a
/// mark at each limit.
class Meter {
  final double? value;
  final double max;
  final List<double> ticks;

  const Meter({required this.value, required this.max, required this.ticks});
}

class Figure {
  final String value;
  final String label;

  /// A second, smaller fact next to the label.
  final String? note;
  final Meter meter;
  final FigureHint hint;
  final String hintText;

  /// Drawn on a tint: the pause going on now.
  final bool emphasized;

  const Figure({
    required this.value,
    required this.label,
    required this.meter,
    required this.hint,
    this.hintText = '',
    this.note,
    this.emphasized = false,
  });
}

class LevelModel {
  final LevelState state;
  final String word;

  /// The one thing to do.
  final String action;
  final List<Figure> figures;

  const LevelModel({
    required this.state,
    required this.word,
    required this.action,
    required this.figures,
  });
}

/// The words and figures of the gauge, in the panel and the window. Minutes
/// are written ′ where room is short.
class LevelFormatter {
  const LevelFormatter();

  static String minutes(Duration duration) => '${duration.inMinutes}′';

  String word(LevelState state) => switch (state) {
    LevelState.early => 'Too early',
    LevelState.calm => 'Calm',
    LevelState.busy => 'Busy',
    LevelState.overloaded => 'Overloaded',
  };

  String levelName(LoadLevel level) => word(stateOf(level));

  LevelState stateOf(LoadLevel level) => switch (level) {
    LoadLevel.steady => LevelState.calm,
    LoadLevel.stretched => LevelState.busy,
    LoadLevel.overloaded => LevelState.overloaded,
  };

  LevelState state(LoadEntity? load) => load == null || !load.isMeaningful
      ? LevelState.early
      : stateOf(load.level);

  /// Null while the load is not read yet.
  LevelModel? format(LoadEntity? load) {
    if (load == null) return null;
    final state = this.state(load);
    return LevelModel(
      state: state,
      word: word(state),
      action: action(load),
      figures: figures(load),
    );
  }

  String action(LoadEntity load) {
    final rules = load.settings;
    if (!load.isMeaningful) {
      final left = rules.minimumActiveMinutes - load.observed.inMinutes;
      return 'Ready in ${left < 1 ? 1 : left}′.';
    }
    final signals = load.signals;
    return switch (load.level) {
      LoadLevel.steady => 'Nothing to do. Keep going.',
      LoadLevel.overloaded => 'Stop for ${rules.breakMinutes}′, then pick one.',
      LoadLevel.stretched when signals.contains(LoadSignal.fastSwitching) =>
        'Finish one thing first.',
      LoadLevel.stretched when signals.contains(LoadSignal.noBreak) =>
        'Take ${rules.breakMinutes}′ away from the screen.',
      LoadLevel.stretched => 'Park a session you are not using.',
    };
  }

  List<Figure> figures(LoadEntity load) {
    final rules = load.settings;
    final judged = load.isMeaningful;
    final signals = load.signals;
    FigureHint hint(bool high) =>
        !judged ? FigureHint.none : (high ? FigureHint.high : FigureHint.ok);

    final perHour = load.switchesPerHour;
    final switchesHigh =
        signals.contains(LoadSignal.fastSwitching) ||
        signals.contains(LoadSignal.veryFastSwitching);
    final since = load.sinceLastPrompt;
    final longest = load.longestGap;
    final breakMax = rules.breakMinutes * 3.0;
    final pauseHint = longest == null
        ? FigureHint.none
        : hint(signals.contains(LoadSignal.noBreak));
    final sessionsHigh = signals.contains(LoadSignal.manySessions);

    return [
      Figure(
        value: '${perHour.round()}',
        label: 'switches an hour',
        meter: Meter(
          value: perHour,
          max: rules.overloadedSwitchesPerHour * 1.2,
          ticks: [
            rules.stretchedSwitchesPerHour.toDouble(),
            rules.overloadedSwitchesPerHour.toDouble(),
          ],
        ),
        hint: hint(switchesHigh),
        hintText: switchesHigh ? 'a lot' : 'ok',
      ),
      Figure(
        value: since == null ? '–' : minutes(since),
        label: 'pause',
        note: longest == null ? null : 'longest ${minutes(longest)}',
        meter: Meter(
          value: longest == null
              ? null
              : (longest.inSeconds / 60).clamp(0, breakMax).toDouble(),
          max: breakMax,
          ticks: [rules.breakMinutes.toDouble()],
        ),
        hint: pauseHint,
        hintText: pauseHint == FigureHint.high ? 'no break' : 'ok',
        emphasized: true,
      ),
      Figure(
        value: '${load.openSessions}',
        label: 'sessions open',
        meter: Meter(
          value: load.openSessions.toDouble(),
          max: rules.maxOpenSessions * 2.0,
          ticks: [rules.maxOpenSessions.toDouble()],
        ),
        hint: hint(sessionsHigh),
        hintText: sessionsHigh ? 'a lot' : 'ok',
      ),
    ];
  }
}
