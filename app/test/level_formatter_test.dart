import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/presentation/formatters/level_formatter.dart';
import 'package:unswitch_core/unswitch_core.dart';

LoadEntity load({
  LoadLevel level = LoadLevel.steady,
  Set<LoadSignal> signals = const {},
  bool meaningful = true,
  Duration observed = const Duration(minutes: 60),
  double perHour = 2,
  int open = 2,
  Duration? longest = const Duration(minutes: 12),
  Duration? since = const Duration(minutes: 4),
}) => LoadEntity(
  settings: LoadSettingsEntity.studyDefaults,
  level: level,
  signals: signals,
  isMeaningful: meaningful,
  observed: observed,
  switches: perHour.round(),
  switchesPerHour: perHour,
  openSessions: open,
  longestGap: longest,
  sinceLastPrompt: since,
);

void main() {
  const format = LevelFormatter();

  test('too early: no verdict, and when it will have one', () {
    final model = format.format(
      load(meaningful: false, observed: const Duration(minutes: 8)),
    )!;
    expect(model.state, LevelState.early);
    expect(model.word, 'Too early');
    expect(model.action, 'Ready in 12′.');
    expect(model.figures.map((f) => f.hint), everyElement(FigureHint.none));
  });

  test('calm: nothing to do, every figure ok', () {
    final model = format.format(load())!;
    expect(model.word, 'Calm');
    expect(model.action, 'Nothing to do. Keep going.');
    expect(model.figures.map((f) => f.hint), everyElement(FigureHint.ok));
  });

  test('busy from switching: the switches say a lot', () {
    final model = format.format(
      load(
        level: LoadLevel.stretched,
        signals: {LoadSignal.fastSwitching},
        perHour: 9,
      ),
    )!;
    expect(model.word, 'Busy');
    expect(model.action, 'Finish one thing first.');
    final switches = model.figures.first;
    expect(switches.value, '9');
    expect(switches.label, 'switches an hour');
    expect(switches.hint, FigureHint.high);
    expect(switches.meter.ticks, [6, 30]);
  });

  test('the pause: the one going on, judged by the longest', () {
    final calm = format.figures(load())[1];
    expect(calm.value, '4′');
    expect(calm.note, 'longest 12′');
    expect(calm.hint, FigureHint.ok);
    expect(calm.emphasized, isTrue);

    final noBreak = format.figures(
      load(
        level: LoadLevel.stretched,
        signals: {LoadSignal.noBreak},
        longest: const Duration(minutes: 3),
        since: const Duration(minutes: 1),
      ),
    )[1];
    expect(noBreak.value, '1′');
    expect(noBreak.hint, FigureHint.high);
    expect(noBreak.hintText, 'no break');

    // Before a whole window, the longest is not known: no verdict.
    final unknown = format.figures(load(longest: null))[1];
    expect(unknown.hint, FigureHint.none);
    expect(unknown.note, isNull);
  });

  test('overloaded: stop for a break, then pick one', () {
    final model = format.format(
      load(
        level: LoadLevel.overloaded,
        signals: {LoadSignal.noBreak, LoadSignal.manySessions},
        open: 5,
      ),
    )!;
    expect(model.word, 'Overloaded');
    expect(model.action, 'Stop for 5′, then pick one.');
    expect(model.figures.last.hint, FigureHint.high);
  });
}
