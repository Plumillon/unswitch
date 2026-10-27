import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/presentation/formatters/dashboard_formatter.dart';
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
    expect(format.subtitle(load()), contains('Slower is fine'));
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
    expect(rows[1].value, 'longest gap 4 min');
    expect(rows[1].level, LoadLevel.stretched);
    expect(rows[2].value, '4');
    expect(rows[2].level, LoadLevel.steady);
    expect(format.signals(load(perHour: 31))[0].level, LoadLevel.overloaded);
    expect(format.signals(load(gap: null))[1].value, 'not yet known');
  });

  test('waiting sessions show a clock time, never a running timer', () {
    final since = DateTime(2026, 10, 27, 14, 32);
    final rows = format.waiting(
      WaitingQueueEntity(
        sessions: [
          WaitingSessionEntity(
            sessionKey: 'claude-code:a',
            agent: 'claude-code',
            project: '3f9a12ffff',
            reason: WaitReason.needsInput,
            since: since.toUtc(),
          ),
        ],
        quality: DataQuality.complete,
        excludedAgents: const [],
        asOf: DateTime.utc(2026),
      ),
    );
    expect(rows.single.title, 'claude-code · 3f9a12');
    expect(rows.single.detail, 'Needs a decision, since 14:32');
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
      decisions: const MetricResultEntity.complete(4),
      finished: const MetricResultEntity.complete(11),
      fatigue: null,
      byAgent: const [],
    );
    final figures = {for (final f in format.today(report, null)) f.label: f};
    expect(figures['Active']!.value, '2 h 10');
    expect(figures['Switches an hour']!.note, 'Without cursor');
    expect(figures['Decisions asked']!.value, '4');
    expect(figures['Finished turns']!.value, '11');
    expect(figures['Response time, median']!.value, '26 s');
    expect(
      figures['Response time, median']!.note,
      '90% within 2 min, 12 answers',
    );
    expect(figures['Sessions at once, max']!.note, 'average 2.8');
    expect(figures['Fatigue']!.note, contains('unswitch fatigue'));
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
}
