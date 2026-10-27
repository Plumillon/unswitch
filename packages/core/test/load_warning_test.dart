import 'dart:io';

import 'package:test/test.dart';
import 'package:unswitch_core/data.dart';
import 'package:unswitch_core/unswitch_core.dart';

import 'support/fakes.dart';

class _RecordingStdout implements StdoutDataSource {
  final List<String> written = [];
  @override
  void write(String text) => written.add(text);
}

void main() {
  late Directory folder;
  late FileDataSource files;
  late EventRepositoryImpl events;
  late LoadSettingsRepositoryImpl settings;
  final now = DateTime.utc(2026, 10, 27, 12);

  setUp(() {
    folder = tempDataFolder();
    files = FileDataSource(folder);
    events = EventRepositoryImpl(files, const AgentEventMapper());
    settings = LoadSettingsRepositoryImpl(files, const LoadSettingsMapper());
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<void> overload() async {
    for (var m = 20, i = 0; m >= 0; m -= 2, i++) {
      await events.append(
        AgentEventEntity(
          timestamp: now.subtract(Duration(minutes: m)),
          type: EventType.humanInput,
          agent: 'agent-a',
          sessionKey: 'agent-a:s${i % 2}',
          project: 'p',
          adapterVersion: '1',
        ),
      );
    }
  }

  CheckOverloadUseCase check(DateTime at) => CheckOverloadUseCase(
    SilentLogger(),
    events,
    settings,
    AgentCapabilitiesRepositoryImpl([FullAdapter(), TurnOnlyAdapter()]),
    AgentReplyRepositoryImpl(_RecordingStdout(), [
      FullAdapter(),
      TurnOnlyAdapter(),
    ]),
    WarningRepositoryImpl(files, const WarningTimeMapper()),
    FixedClock(at),
  );

  test('warns when overloaded, then not again within the cooldown', () async {
    await overload();
    expect(
      (await check(now).call(param: 'agent-a'))!.level,
      LoadLevel.overloaded,
    );
    expect(
      await check(now.add(const Duration(minutes: 30))).call(param: 'agent-a'),
      isNull,
    );
  });

  test(
    'no warning when the agent cannot show one, or warnings are off',
    () async {
      await overload();
      expect(await check(now).call(param: 'agent-b'), isNull);

      await settings.save(
        LoadSettingsEntity.studyDefaults.copyWith(warningsEnabled: false),
      );
      expect(await check(now).call(param: 'agent-a'), isNull);

      await settings.save(
        LoadSettingsEntity.studyDefaults.copyWith(
          warningsDisabledFor: {'agent-a'},
        ),
      );
      expect(await check(now).call(param: 'agent-a'), isNull);
    },
  );

  test('no warning when steady', () async {
    expect(await check(now).call(param: 'agent-a'), isNull);
  });

  test('the warning goes out through the agent\'s own output', () async {
    final stdout = _RecordingStdout();
    await WarnInChatUseCase(
      SilentLogger(),
      AgentReplyRepositoryImpl(stdout, [FullAdapter()]),
    ).call(
      param: const WarnInChatInput(agent: 'agent-a', message: 'slow down'),
    );
    expect(stdout.written, ['WARN:slow down']);
  });

  test('settings: defaults when missing or unreadable, partial files keep defaults', () async {
    expect(await settings.read(), LoadSettingsEntity.studyDefaults);
    File('${folder.path}/settings.json').writeAsStringSync('{ broken');
    expect(await settings.read(), LoadSettingsEntity.studyDefaults);
    File('${folder.path}/settings.json')
        .writeAsStringSync('{"break_minutes": 10}');
    expect(
      await settings.read(),
      LoadSettingsEntity.studyDefaults.copyWith(breakMinutes: 10),
    );
  });

  test('settings round trip, and invalid settings are refused', () async {
    final custom = LoadSettingsEntity.studyDefaults.copyWith(
      overloadedSwitchesPerHour: 40,
      warningsDisabledFor: {'agent-b'},
    );
    expect(
      await SaveLoadSettingsUseCase(
        SilentLogger(),
        settings,
      ).call(param: custom),
      isTrue,
    );
    expect(await settings.read(), custom);
    expect(
      await SaveLoadSettingsUseCase(
        SilentLogger(),
        settings,
      ).call(param: custom.copyWith(stretchedSwitchesPerHour: 50)),
      isFalse,
    );
    expect(await settings.read(), custom);
  });

  test('readSince reads only the end of a long history', () async {
    for (var i = 0; i < 3000; i++) {
      await events.append(
        AgentEventEntity(
          timestamp: now.subtract(Duration(minutes: 3000 - i)),
          type: EventType.agentDone,
          agent: 'agent-a',
          sessionKey: 'agent-a:s',
          project: 'p',
          adapterVersion: '1',
        ),
      );
    }
    final recent = await events.readSince(
      now.subtract(const Duration(minutes: 60)),
    );
    expect(recent, hasLength(60));
    expect(recent.first.timestamp, now.subtract(const Duration(minutes: 60)));
    final all = await events.readSince(DateTime.utc(2000));
    expect(all, hasLength(3000));
  });

  test(
    'a test shows once in every session within 10 minutes, only where it can',
    () async {
      final warnings = WarningRepositoryImpl(files, const WarningTimeMapper());
      final replies = AgentReplyRepositoryImpl(_RecordingStdout(), [
        FullAdapter(),
        TurnOnlyAdapter(),
      ]);
      TakeTestWarningUseCase take(DateTime at) => TakeTestWarningUseCase(
        SilentLogger(),
        warnings,
        replies,
        FixedClock(at),
      );
      TakeTestWarningInput prompt(String agent, String session) =>
          TakeTestWarningInput(agent: agent, sessionKey: '$agent:$session');

      expect(await take(now).call(param: prompt('agent-a', 's1')), isFalse);
      await ArmTestWarningUseCase(
        SilentLogger(),
        warnings,
        FixedClock(now),
      ).call(param: null);

      final soon = now.add(const Duration(minutes: 2));
      expect(await take(soon).call(param: prompt('agent-b', 'x')), isFalse);
      expect(await take(soon).call(param: prompt('agent-a', 's1')), isTrue);
      expect(await take(soon).call(param: prompt('agent-a', 's1')), isFalse);
      expect(await take(soon).call(param: prompt('agent-a', 's2')), isTrue);
      expect((await warnings.readTest())!.shownIn, [
        'agent-a:s1',
        'agent-a:s2',
      ]);

      final late = now.add(const Duration(minutes: 11));
      expect(await take(late).call(param: prompt('agent-a', 's3')), isFalse);
    },
  );

  test('shown warnings: recorded, and only new ones are watched', () async {
    final warnings = WarningRepositoryImpl(files, const WarningTimeMapper());
    await warnings.recordShown(
      ShownWarningEntity(at: now, kind: WarningKind.test, sessionKey: 'a:old'),
    );
    final seen = <ShownWarningEntity>[];
    final subscription = warnings.watchShown().listen(seen.add);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await warnings.recordShown(
      ShownWarningEntity(
        at: now,
        kind: WarningKind.overload,
        sessionKey: 'a:new',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 2500));
    await subscription.cancel();
    expect(seen.map((w) => (w.kind, w.sessionKey)), [
      (WarningKind.overload, 'a:new'),
    ]);
  });
}
