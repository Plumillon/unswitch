import 'dart:io';

import 'package:test/test.dart';
import 'package:unswitch_core/data.dart';
import 'package:unswitch_core/unswitch_core.dart';

import 'support/fakes.dart';

void main() {
  late Directory folder;
  setUp(() => folder = tempDataFolder());
  tearDown(() => folder.deleteSync(recursive: true));

  test(
    'time per level per day, idle time left out, longest overloaded run',
    () async {
      final files = FileDataSource(folder);
      final events = EventRepositoryImpl(files, const AgentEventMapper());
      // Yesterday 10:00 to 11:00 local: a switch every minute (overloaded once
      // 20 minutes of activity are seen). Nothing else.
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1, 10);
      for (var m = 0; m <= 60; m++) {
        await events.append(
          AgentEventEntity(
            timestamp: yesterday.add(Duration(minutes: m)).toUtc(),
            type: EventType.humanInput,
            agent: 'agent-a',
            sessionKey: 'agent-a:s${m % 2}',
            project: 'p',
            adapterVersion: '1',
          ),
        );
      }

      final history = await BuildLoadHistoryUseCase(
        SilentLogger(),
        events,
        LoadSettingsRepositoryImpl(files, const LoadSettingsMapper()),
        AgentCapabilitiesRepositoryImpl([FullAdapter()]),
        FixedClock(now),
      ).call(param: 2);

      expect(history.days, hasLength(2));
      final day = history.days.first;
      expect(day.day, DateTime(now.year, now.month, now.day - 1));
      // Samples every 5 min from 10:20 (20 min seen) to 11:00 while overloaded,
      // then while the last hour still holds those switches.
      expect(
        day.timeAt(LoadLevel.overloaded),
        greaterThan(const Duration(minutes: 30)),
      );
      expect(day.longestOverloaded, day.timeAt(LoadLevel.overloaded));
      expect(day.activeTime, lessThan(const Duration(hours: 3)));
      expect(history.days.last.activeTime, Duration.zero);
      expect(history.shareAt(LoadLevel.overloaded), greaterThan(0.5));
    },
  );
}
