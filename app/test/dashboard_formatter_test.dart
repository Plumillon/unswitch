import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/presentation/formatters/dashboard_formatter.dart';
import 'package:unswitch_app/presentation/formatters/load_guide_formatter.dart';
import 'package:unswitch_core/unswitch_core.dart';

LoadEntity load({
  double perHour = 10.3,
  int switches = 10,
  Duration? gap = const Duration(minutes: 4),
  Set<LoadSignal> signals = const {
    LoadSignal.fastSwitching,
    LoadSignal.noBreak,
  },
  LoadLevel level = LoadLevel.overloaded,
  int open = 4,
  bool meaningful = true,
  Duration observed = const Duration(minutes: 58),
}) => LoadEntity(
  settings: LoadSettingsEntity.studyDefaults,
  level: level,
  signals: signals,
  isMeaningful: meaningful,
  observed: observed,
  switches: switches,
  switchesPerHour: perHour,
  openSessions: open,
  longestGap: gap,
);

void main() {
  const format = DashboardFormatter();

  test('headline and subtitle', () {
    expect(format.headline(load()), 'Overloaded');
    expect(
      format.subtitle(load()),
      'Your attention load, from your prompts of the last 58 min.',
    );
    final early = load(
      meaningful: false,
      observed: const Duration(minutes: 12),
    );
    expect(format.headline(early), 'Too early to tell');
    expect(
      format.subtitle(early),
      startsWith('12 of 20 min of activity so far'),
    );
  });

  test('each signal shows its value, its thresholds and its level', () {
    final rows = format.signals(load());
    expect(rows.map((r) => r.title), [
      'Switches between sessions',
      'Breaks',
      'Sessions open',
    ]);
    expect(rows[0].value, '10.3 an hour');
    expect(rows[0].detail, contains('one every 5 min'));
    expect(rows[0].detail, contains('stretched above 6, overloaded from 30'));
    expect(rows[0].level, LoadLevel.stretched);
    expect(rows[1].value, 'longest 4 min');
    expect(rows[1].level, LoadLevel.stretched);
    expect(rows[2].value, '4');
    expect(rows[2].level, LoadLevel.steady);
    expect(format.signals(load(perHour: 31))[0].level, LoadLevel.overloaded);
    expect(format.signals(load(gap: null))[1].value, 'not yet known');
  });

  test('today: every figure, partial ones named', () {
    final report = DailyReportEntity(
      day: DateTime(2026, 10, 27),
      activeAgents: const ['claude-code', 'cursor'],
      activeTime: const Duration(hours: 2, minutes: 10),
      switchesPerHour: const MetricResultEntity(
        value: 6,
        quality: DataQuality.partial,
        excludedAgents: ['cursor'],
      ),
      responseLatency: const MetricResultEntity.complete(
        LatencyEntity(
          median: Duration(seconds: 26),
          p90: Duration(minutes: 2, seconds: 52),
          samples: 12,
        ),
      ),
      concurrentSessions: const MetricResultEntity.complete(
        ConcurrencyEntity(max: 3, average: 2.8),
      ),
      prompts: const MetricResultEntity.complete(12),
      decisions: const MetricResultEntity.complete(4),
      finished: const MetricResultEntity.complete(11),
      fatigue: null,
      byAgent: const [],
    );
    final figures = {for (final f in format.today(report, null)) f.label: f};
    expect(figures['Active']!.value, '2 h 10');
    expect(figures['Switches an hour']!.note, 'Without cursor');
    expect(figures['Prompts sent']!.value, '12');
    expect(figures['Decisions asked']!.value, '4');
    expect(figures['Finished turns']!.value, '11');
    expect(figures['Response time, median']!.value, '26 s');
    expect(
      figures['Response time, median']!.note,
      '90% within 2 min, 12 answers',
    );
    expect(figures['Sessions at once, max']!.note, 'average 2.8');
    expect(figures['Fatigue']!.note, 'click to record, any day');
    expect(figures['Fatigue']!.editable, isTrue);
  });

  test('the pace between switches shows seconds under 2 minutes', () {
    expect(
      format.signals(load(perHour: 38.6, switches: 29))[0].detail,
      contains('one every 93 s'),
    );
    expect(
      format.signals(load(perHour: 6, switches: 6))[0].detail,
      contains('one every 10 min'),
    );
  });

  test('each signal is a scale: zones, threshold marks, a dot', () {
    final rows = format.signals(load(perHour: 10.3, open: 5));
    final switching = rows[0].scale;
    expect(switching.value, 10.3);
    expect(switching.ticks.map((t) => (t.at, t.label)), [
      (6.0, '6'),
      (30.0, '30'),
    ]);
    expect(switching.zones.map((z) => (z.from, z.to, z.level)), [
      (0.0, 6.0, LoadLevel.steady),
      (6.0, 30.0, LoadLevel.stretched),
      (30.0, 45.0, LoadLevel.overloaded),
    ]);

    // Breaks: short gaps are the strained side; a long gap sits at the end.
    final breaks = rows[1].scale;
    expect(breaks.value, 4);
    expect(breaks.zones.first.level, LoadLevel.stretched);
    expect(
      format.signals(load(gap: const Duration(hours: 1)))[1].scale.value,
      15,
    );
    expect(format.signals(load(gap: null))[1].scale.value, isNull);

    // Past the scale, it grows so the dot still fits.
    expect(format.signals(load(perHour: 60))[0].scale.max, closeTo(66, 0.01));
    expect(rows[2].scale.ticks.single.label, '4');
  });

  test('the guide: plain meaning, following the person\'s own rules', () {
    const guide = LoadGuideFormatter();
    const rules = LoadSettingsEntity.studyDefaults;
    expect(
      guide.meaning(LoadLevel.overloaded, rules),
      'Several signs of strain at once, or a switch every 2 minutes or less.',
    );
    expect(
      guide.meaning(
        LoadLevel.overloaded,
        rules.copyWith(overloadedSwitchesPerHour: 40),
      ),
      contains('every 90 seconds'),
    );
    expect(
      guide.action(load()),
      'Pick one session. The others can wait 10 minutes.',
    );
    expect(
      guide.action(
        load(level: LoadLevel.stretched, signals: {LoadSignal.noBreak}),
      ),
      'Take 5 minutes away from the screen.',
    );
    expect(guide.action(load(level: LoadLevel.steady, signals: {})), isNull);
    expect(guide.action(load(meaningful: false)), isNull);
    for (final signal in LoadSignal.values) {
      expect(guide.why(signal), matches(RegExp(r'\(.+ \d{4}\)|UK HSE')));
    }
  });
}
