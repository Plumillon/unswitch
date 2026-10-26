import 'dart:async';
import 'dart:io';

import 'package:test/test.dart';
import 'package:unswitch_core/data.dart';
import 'package:unswitch_core/unswitch_core.dart';

import 'support/fakes.dart';

void main() {
  late Directory folder;

  setUp(() => folder = tempDataFolder());
  tearDown(() => folder.deleteSync(recursive: true));

  test('reflects an event appended after it started', () async {
    final files = FileDataSource(folder);
    final repository = EventRepositoryImpl(files, const AgentEventMapper());
    final now = DateTime.now().toUtc();
    AgentEventEntity at(
      EventType type,
      String session,
      Duration ago, {
      String agent = 'agent-a',
    }) => AgentEventEntity(
      timestamp: now.subtract(ago),
      type: type,
      agent: agent,
      sessionKey: '$agent:$session',
      project: 'p',
      adapterVersion: '1',
    );

    await repository.append(
      at(EventType.agentDone, 's1', const Duration(minutes: 5)),
    );
    await repository.append(
      at(
        EventType.agentDone,
        'b1',
        const Duration(minutes: 5),
        agent: 'agent-b',
      ),
    );

    final useCase = WatchWaitingQueueUseCase(
      SilentLogger(),
      repository,
      AgentCapabilitiesRepositoryImpl([FullAdapter(), TurnOnlyAdapter()]),
      FixedClock(now),
    );
    final queues = StreamIterator(
      useCase.execute(param: SessionTracker.defaultStaleAfter),
    );

    Future<WaitingQueueEntity> nextMatching(
      bool Function(WaitingQueueEntity) test,
    ) async {
      while (await queues.moveNext().timeout(const Duration(seconds: 10))) {
        if (test(queues.current)) return queues.current;
      }
      throw StateError('stream ended');
    }

    final initial = await nextMatching(
      (q) => q.sessions.length == 1 && q.excludedAgents.isNotEmpty,
    );
    expect(initial.sessions.single.sessionKey, 'agent-a:s1');
    expect(initial.quality, DataQuality.partial);
    expect(initial.excludedAgents, ['agent-b']);

    await repository.append(at(EventType.agentNeedsInput, 's2', Duration.zero));
    final grown = await nextMatching((q) => q.sessions.length == 2);
    expect(grown.sessions.last.reason, WaitReason.needsInput);

    await repository.append(at(EventType.humanInput, 's1', Duration.zero));
    final answered = await nextMatching((q) => q.sessions.length == 1);
    expect(answered.sessions.single.sessionKey, 'agent-a:s2');

    await queues.cancel();
  });
}
