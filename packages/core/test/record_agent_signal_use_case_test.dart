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
      AgentSignalRepositoryImpl(
        FakeStdinDataSource(payload),
        TranscriptDataSource(root ?? folder),
        [FullAdapter(), TurnOnlyAdapter()],
        const AgentSignalMapper(),
      ),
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

  group('prompts from a transcript', () {
    late File transcript;
    setUp(() => transcript = File('${folder.path}/transcript.jsonl'));

    Future<AgentEventEntity?> hook(String payload) =>
        useCaseFor('$payload|${transcript.path}').call(
          param: const RecordAgentSignalInput(
            agent: 'agent-a',
            nativeEvent: 'x',
          ),
        );

    List<String> events() {
      final file = File('${folder.path}/events.jsonl');
      return file.existsSync() ? file.readAsLinesSync() : const [];
    }

    test('only lines from the person count, at their own time', () async {
      transcript.writeAsStringSync('person|s1|2026-10-20T08:00:00Z\n');
      // First sight: the history is not counted.
      await hook('sessionStart|s1|/w');
      expect(events().where((l) => l.contains('human.input')), isEmpty);

      transcript.writeAsStringSync(
        'person|s1|2026-10-20T09:58:00Z\n'
        'automatic|s1|2026-10-20T09:59:00Z\n'
        'person|s1|2026-10-20T09:59:30Z\n'
        'person|s1|2026-10-20T09:59:59', // still being written
        mode: FileMode.append,
      );
      final submitted = await hook('submitted|s1|/w');
      // The submission itself is returned (a warning may show) but not stored.
      expect(submitted!.type, EventType.humanInput);
      final prompts = events().where((l) => l.contains('human.input')).toList();
      expect(prompts, hasLength(2));
      expect(prompts[0], contains('"ts":"2026-10-20T09:58:00.000Z"'));
      expect(prompts[1], contains('"ts":"2026-10-20T09:59:30.000Z"'));

      // The unfinished line counts once complete, and nothing twice.
      transcript.writeAsStringSync('Z\n', mode: FileMode.append);
      await hook('agentDone|s1|/w');
      await hook('agentDone|s1|/w');
      expect(events().where((l) => l.contains('human.input')), hasLength(3));
    });

    test('many hooks in a row: each line counts once', () async {
      transcript.writeAsStringSync('');
      await hook('sessionStart|s1|/w');
      transcript.writeAsStringSync(
        [
          for (var i = 0; i < 50; i++)
            'person|s1|2026-10-20T09:00:${'$i'.padLeft(2, '0')}Z\n',
        ].join(),
        mode: FileMode.append,
      );
      await Future.wait([for (var i = 0; i < 8; i++) hook('agentDone|s1|/w')]);
      expect(events().where((l) => l.contains('human.input')), hasLength(50));
    });
  });
}
