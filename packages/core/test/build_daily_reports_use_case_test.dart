import 'dart:io';

import 'package:unswitch_core/unswitch_core.dart';
import 'package:unswitch_core/data.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

void main() {
  late Directory folder;
  late FileDataSource files;

  setUp(() {
    folder = tempDataFolder();
    files = FileDataSource(folder);
  });

  tearDown(() => folder.deleteSync(recursive: true));

  Future<DailyReportEntity> reportOf(
    List<String> eventLines,
    List<AgentAdapter> adapters,
  ) async {
    File('${folder.path}/events.jsonl')
        .writeAsStringSync('${eventLines.join('\n')}\n');
    final useCase = BuildDailyReportsUseCase(
      SilentLogger(),
      EventRepositoryImpl(files, const AgentEventMapper()),
      FatigueRepositoryImpl(files, const FatigueEntryMapper()),
      AgentCapabilitiesRepositoryImpl(adapters),
      FixedClock(DateTime.utc(2026, 10, 20, 12, 30)),
    );
    final reports = await useCase.call(param: 1);
    return reports.single;
  }

  final mixed = File('test/fixtures/mixed_agents.jsonl').readAsLinesSync();
  final adapters = [FullAdapter(), TurnOnlyAdapter()];

  group('mixed agents, one lacking human.input', () {
    test('switches per hour is partial and names the excluded agent', () async {
      final report = await reportOf(mixed, adapters);

      expect(report.activeAgents, ['agent-a', 'agent-b']);
      expect(report.switchesPerHour.quality, DataQuality.partial);
      expect(report.switchesPerHour.excludedAgents, ['agent-b']);
      // 3 switches over agent-a's 6 active 10-minute windows (1 hour).
      expect(report.switchesPerHour.value, 3.0);
    });

    test(
      'response latency is partial, median and p90 by nearest rank',
      () async {
        final report = await reportOf(mixed, adapters);

        expect(report.responseLatency.quality, DataQuality.partial);
        expect(report.responseLatency.excludedAgents, ['agent-b']);
        final latency = report.responseLatency.value!;
        expect(latency.samples, 2);
        expect(latency.median, const Duration(minutes: 10));
        expect(latency.p90, const Duration(minutes: 15));
      },
    );

    test(
      'concurrency is complete: both agents report session bounds',
      () async {
        final report = await reportOf(mixed, adapters);

        expect(report.concurrentSessions.quality, DataQuality.complete);
        final concurrency = report.concurrentSessions.value!;
        expect(concurrency.max, 3);
        expect(concurrency.average, closeTo(19 / 7, 1e-9));
      },
    );

    test(
      'decisions are partial without agent-b, finished turns complete',
      () async {
        final report = await reportOf(mixed, adapters);
        final byAgent = {for (final b in report.byAgent) b.agent: b};

        // agent-b reports no agent.needs_input: left out, and named.
        expect(report.decisions.value, 1);
        expect(report.decisions.quality, DataQuality.partial);
        expect(report.decisions.excludedAgents, ['agent-b']);
        // Both agents report agent.done: a1 at 10:10, b1 at 10:40.
        expect(report.finished.value, 2);
        expect(report.finished.quality, DataQuality.complete);
        expect(byAgent['agent-a']!.finished.value, 1);
        expect(byAgent['agent-b']!.finished.value, 1);
        expect(byAgent['agent-b']!.decisions.value, isNull);
      },
    );

    test('prompts: only agents that report them, the others named', () async {
      final report = await reportOf(mixed, adapters);
      final byAgent = {for (final b in report.byAgent) b.agent: b};

      // agent-a typed 4 prompts; agent-b reports no human.input.
      expect(report.prompts.value, 4);
      expect(report.prompts.quality, DataQuality.partial);
      expect(report.prompts.excludedAgents, ['agent-b']);
      expect(byAgent['agent-a']!.prompts.value, 4);
      expect(byAgent['agent-b']!.prompts.value, isNull);
    });

    test('per-agent breakdown leaves the lacking agent blank', () async {
      final report = await reportOf(mixed, adapters);
      final byAgent = {for (final b in report.byAgent) b.agent: b};

      expect(byAgent['agent-a']!.switchesPerHour.value, 3.0);
      expect(byAgent['agent-a']!.switchesPerHour.quality, DataQuality.complete);
      expect(byAgent['agent-b']!.switchesPerHour.value, isNull);
      expect(byAgent['agent-b']!.switchesPerHour.quality, DataQuality.partial);
      expect(byAgent['agent-b']!.concurrentSessions.value!.max, 1);
    });

    test(
      'an agent with no registered adapter counts as lacking everything',
      () async {
        final report = await reportOf(mixed, [FullAdapter()]);

        expect(report.concurrentSessions.quality, DataQuality.partial);
        expect(report.concurrentSessions.excludedAgents, ['agent-b']);
      },
    );
  });

  test('a single fully capable agent gives complete results', () async {
    final onlyA = mixed.where((line) => line.contains('"agent-a"')).toList();
    final report = await reportOf(onlyA, adapters);

    expect(report.switchesPerHour.quality, DataQuality.complete);
    expect(report.responseLatency.quality, DataQuality.complete);
    expect(report.concurrentSessions.quality, DataQuality.complete);
  });

  test('fatigue is the day\'s last score, blank when missing', () async {
    expect((await reportOf(mixed, adapters)).fatigue, isNull);

    final fatigue = FatigueRepositoryImpl(files, const FatigueEntryMapper());
    await fatigue.append(
      FatigueEntryEntity(timestamp: DateTime.utc(2026, 10, 20, 9), score: 2),
    );
    await fatigue.append(
      FatigueEntryEntity(timestamp: DateTime.utc(2026, 10, 20, 11), score: 4),
    );
    expect((await reportOf(mixed, adapters)).fatigue, 4);
  });

  test(
    'a silent session still counts as open, but not as active time',
    () async {
      String line(String ts, String event, String session) =>
          '{"ts":"$ts","event":"$event","agent":"agent-a",'
          '"session_key":"agent-a:$session","project":"p",'
          '"adapter_version":"1.0.0","schema_version":1}';
      final report = await reportOf([
        // s1 asks, then waits with no event until the clock (12:30).
        line('2026-10-20T10:00:00.000Z', 'session.start', 's1'),
        line('2026-10-20T10:05:00.000Z', 'agent.done', 's1'),
        // s2 is worked on later, then ended.
        line('2026-10-20T11:00:00.000Z', 'session.start', 's2'),
        line('2026-10-20T11:05:00.000Z', 'human.input', 's2'),
        line('2026-10-20T11:15:00.000Z', 'session.end', 's2'),
      ], adapters);

      // Open: s1 from 10:00 to 12:30 (16 windows), s2 from 11:00 to 11:15 (2).
      expect(report.concurrentSessions.value!.max, 2);
      expect(report.concurrentSessions.value!.average, closeTo(18 / 16, 1e-9));
      // Active: s1 10:00 to 10:05 (1 window), s2 11:00 to 11:15 (2 windows).
      expect(report.activeTime, const Duration(minutes: 30));
    },
  );

  test('a session left open yesterday counts today until it goes stale', () async {
    // 22:00 local the day before; it goes stale at 10:00 local today.
    final lastEvent = DateTime(2026, 10, 19, 22).toUtc().toIso8601String();
    final report = await reportOf([
      '{"ts":"$lastEvent","event":"agent.done","agent":"agent-a",'
          '"session_key":"agent-a:old","project":"p","adapter_version":"1.0.0",'
          '"schema_version":1}',
    ], adapters);
    expect(report.concurrentSessions.value!.max, 1);
    expect(report.activeAgents, isEmpty);
  });
}
