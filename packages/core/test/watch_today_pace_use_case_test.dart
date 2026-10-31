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

  test('counts today\'s switches and open sessions, live', () async {
    final repository = EventRepositoryImpl(
      FileDataSource(folder),
      const AgentEventMapper(),
    );
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    // Midday today, so the test does not depend on the time it runs.
    final noon = dayStart.add(const Duration(hours: 12));
    AgentEventEntity at(EventType type, String session, int minute) =>
        AgentEventEntity(
          timestamp: noon.add(Duration(minutes: minute)).toUtc(),
          type: type,
          agent: 'agent-a',
          sessionKey: 'agent-a:$session',
          project: 'p',
          adapterVersion: '1',
        );

    for (final event in [
      at(EventType.sessionStart, 's1', 0),
      at(EventType.sessionStart, 's2', 0),
      at(EventType.humanInput, 's1', 1),
      at(EventType.humanInput, 's2', 2),
      at(EventType.humanInput, 's1', 3),
      at(EventType.agentNeedsInput, 's2', 4),
      at(EventType.agentNeedsInput, 's2', 6),
      at(EventType.sessionEnd, 's1', 59),
    ]) {
      await repository.append(event);
    }

    final paces = StreamIterator(
      WatchTodayPaceUseCase(
        SilentLogger(),
        repository,
        AgentCapabilitiesRepositoryImpl([FullAdapter()]),
        FixedClock(noon.add(const Duration(minutes: 60))),
      ).execute(param: SessionTracker.defaultStaleAfter),
    );
    Future<PaceEntity> nextMatching(bool Function(PaceEntity) test) async {
      while (await paces.moveNext().timeout(const Duration(seconds: 10))) {
        if (test(paces.current)) return paces.current;
      }
      throw StateError('stream ended');
    }

    // 2 switches over 6 windows of 10 minutes.
    final pace = await nextMatching(
      (p) => p.switchesPerHour.value == 2 && p.openSessions == 1,
    );
    expect(pace.activeTime, const Duration(hours: 1));
    expect(pace.switchingFasterThanResuming, isFalse);
    expect(pace.prompts.value, 3);
    expect(pace.decisions.value, 2);
    await paces.cancel();
  });
}
