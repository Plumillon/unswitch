import 'package:unswitch_cli/src/presentation/formatters/report_table_formatter.dart';
import 'package:unswitch_core/unswitch_core.dart';
import 'package:test/test.dart';

void main() {
  test('flags partial values and lists the agents they leave out', () {
    final report = DailyReportEntity(
      day: DateTime(2026, 10, 20),
      activeAgents: const ['agent-a', 'agent-b'],
      activeTime: const Duration(hours: 1, minutes: 10),
      switchesPerHour: const MetricResultEntity(
        value: 3,
        quality: DataQuality.partial,
        excludedAgents: ['agent-b'],
      ),
      responseLatency: const MetricResultEntity.complete(
        LatencyEntity(
          median: Duration(minutes: 4, seconds: 5),
          p90: Duration(seconds: 42),
          samples: 2,
        ),
      ),
      concurrentSessions: const MetricResultEntity.complete(
        ConcurrencyEntity(max: 3, average: 2.25),
      ),
      prompts: const MetricResultEntity.complete(37),
      decisions: const MetricResultEntity(
        value: 4,
        quality: DataQuality.partial,
        excludedAgents: ['agent-b'],
      ),
      finished: const MetricResultEntity.complete(11),
      fatigue: null,
      byAgent: const [],
    );

    final table = const ReportTableFormatter().format([report], byAgent: false);

    expect(table, contains('2026-10-20'));
    expect(table, contains('1h10'));
    expect(table, contains('3.0*'));
    expect(table, contains('4m05'));
    expect(table, contains('42s'));
    expect(table, contains('2.3'));
    expect(table, contains('2026-10-20 switches/h: without agent-b'));
    expect(table, contains('Prompts'));
    expect(table, contains('37'));
    expect(table, contains('Decisions'));
    expect(table, contains('4*'));
    expect(table, contains('11'));
    expect(table, contains('2026-10-20 decisions: without agent-b'));
    expect(table, isNot(contains('latency: without')));
  });
}
