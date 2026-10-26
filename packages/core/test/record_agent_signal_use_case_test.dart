import 'dart:io';

import 'package:unswitch_core/unswitch_core.dart';
import 'package:unswitch_core/data.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

void main() {
  late Directory folder;

  setUp(() => folder = tempDataFolder());
  tearDown(() => folder.deleteSync(recursive: true));

  RecordAgentSignalUseCase useCaseFor(String payload, {Directory? root}) {
    final files = FileDataSource(root ?? folder);
    return RecordAgentSignalUseCase(
      SilentLogger(),
      AgentSignalRepositoryImpl(FakeStdinDataSource(payload), [
        FullAdapter(),
        TurnOnlyAdapter(),
      ], const AgentSignalMapper()),
      EventRepositoryImpl(files, const AgentEventMapper()),
      PendingDecisionRepositoryImpl(files, const PendingDecisionMapper()),
      FixedClock(DateTime.utc(2026, 10, 20, 10, 0, 0, 123, 456)),
    );
  }

  test(
    'appends one canonical record with a session key and hashed project',
    () async {
      await useCaseFor('humanInput|s1|/Users/me/secret-project').call(
        param: const RecordAgentSignalInput(agent: 'agent-a', nativeEvent: 'x'),
      );

      final lines = File('${folder.path}/events.jsonl').readAsLinesSync();
      expect(lines, hasLength(1));
      expect(
        lines.single,
        matches(
          r'^\{"ts":"2026-10-20T10:00:00\.123Z","event":"human\.input",'
          r'"agent":"agent-a","session_key":"agent-a:s1",'
          r'"project":"[0-9a-f]{16}","adapter_version":"1\.0\.0",'
          r'"schema_version":1\}$',
        ),
      );
      expect(lines.single, isNot(contains('secret-project')));
      expect(lines.single, isNot(contains('/Users')));
    },
  );

  test(
    'the same working directory always gives the same project key',
    () async {
      for (final session in ['s1', 's2']) {
        await useCaseFor('agentDone|$session|/work/repo').call(
          param: const RecordAgentSignalInput(
            agent: 'agent-a',
            nativeEvent: 'x',
          ),
        );
      }
      final events = await EventRepositoryImpl(
        FileDataSource(folder),
        const AgentEventMapper(),
      ).readAll();
      expect(events.map((e) => e.project).toSet(), hasLength(1));
    },
  );

  test('writes nothing when the adapter finds no canonical meaning', () async {
    final event = await useCaseFor('anything').call(
      param: const RecordAgentSignalInput(agent: 'agent-b', nativeEvent: 'x'),
    );
    expect(event, isNull);
    expect(File('${folder.path}/events.jsonl').existsSync(), isFalse);
  });

  test('rejects an agent with no adapter', () {
    expect(
      useCaseFor('').call(
        param: const RecordAgentSignalInput(agent: 'nobody', nativeEvent: 'x'),
      ),
      throwsA(isA<UnknownAgentException>()),
    );
  });

  test('creates a missing data folder', () async {
    final nested = Directory('${folder.path}/a/b');
    await useCaseFor('sessionStart|s1|/w', root: nested).call(
      param: const RecordAgentSignalInput(agent: 'agent-a', nativeEvent: 'x'),
    );
    expect(File('${nested.path}/events.jsonl').existsSync(), isTrue);
  });

  test('agent.working is recorded once per answered decision', () async {
    Future<AgentEventEntity?> send(String payload) => useCaseFor(payload).call(
      param: const RecordAgentSignalInput(agent: 'agent-a', nativeEvent: 'x'),
    );

    // Work with no pending decision: nothing recorded.
    expect(await send('agentWorking|s1|/w'), isNull);
    // A decision, then work: recorded once, then silent again.
    expect(await send('agentNeedsInput|s1|/w'), isNotNull);
    expect((await send('agentWorking|s1|/w'))!.type, EventType.agentWorking);
    expect(await send('agentWorking|s1|/w'), isNull);
    // A decision answered by a typed prompt: later work stays silent.
    await send('agentNeedsInput|s1|/w');
    await send('humanInput|s1|/w');
    expect(await send('agentWorking|s1|/w'), isNull);

    final lines = File('${folder.path}/events.jsonl').readAsLinesSync();
    expect(lines.where((l) => l.contains('"agent.working"')), hasLength(1));
    expect(Directory('${folder.path}/pending').listSync(), isEmpty);
  });
}
