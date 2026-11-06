import 'package:unswitch_core/unswitch_core.dart';

class SilentLogger implements Logger {
  @override
  void info(String message) {}
  @override
  void error(Object error, [StackTrace? stackTrace]) {}
}

class FakeLoadSettingsRepository implements LoadSettingsRepository {
  LoadSettingsEntity saved = LoadSettingsEntity.studyDefaults;

  @override
  Future<LoadSettingsEntity> read() async => saved;
  @override
  Future<void> save(LoadSettingsEntity settings) async => saved = settings;
  @override
  Stream<LoadSettingsEntity> watch() => Stream.value(saved);
}

class FakeLoginItems implements LoginItemRepository {
  @override
  bool isSupported = true;
  @override
  bool isEnabled = false;
  @override
  bool setEnabled(bool enabled) => isEnabled = enabled;
}

class FakeCapabilities implements AgentCapabilitiesRepository {
  @override
  List<AgentCapabilitiesEntity> readAll() => [
    AgentCapabilitiesEntity(
      agent: 'claude-code',
      adapterVersion: '1',
      emits: EventType.values.toSet(),
    ),
    const AgentCapabilitiesEntity(
      agent: 'cursor',
      adapterVersion: '1',
      emits: {},
    ),
  ];
}

class FakeReplies implements AgentReplyRepository {
  @override
  bool canWarn(String agent) => agent == 'claude-code';
  @override
  Future<void> warn(String agent, String message) async {}
}

class FakeHistory extends BuildLoadHistoryUseCase {
  final LoadHistoryEntity history;

  FakeHistory(this.history)
    : super(
        SilentLogger(),
        _NoEvents(),
        FakeLoadSettingsRepository(),
        FakeCapabilities(),
        _NoClock(),
      );

  @override
  Future<LoadHistoryEntity> call({required int param}) async => history;
}

class _NoEvents implements EventRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _NoClock implements Clock {
  @override
  DateTime now() => DateTime.utc(2026);
}

class FakeWarnings implements WarningRepository {
  bool armed = false;
  TestWarningEntity? test;

  @override
  Future<TestWarningEntity?> readTest() async => test;
  @override
  Future<void> saveTest(TestWarningEntity test) async {
    armed = true;
    this.test = test;
  }

  @override
  Future<void> recordShown(ShownWarningEntity warning) async {}
  @override
  Stream<ShownWarningEntity> watchShown() => const Stream.empty();
  @override
  Future<DateTime?> lastWarnedAt() async => null;
  @override
  Future<void> markWarned(DateTime at) async {}
}

class FixedTestClock implements Clock {
  @override
  DateTime now() => DateTime.utc(2026, 10, 27, 12);
}

/// Fatigue scores in memory: never the real data folder.
class FakeFatigue implements FatigueRepository {
  final List<FatigueEntryEntity> entries = [];

  @override
  Future<void> append(FatigueEntryEntity entry) async => entries.add(entry);

  @override
  Future<List<FatigueEntryEntity>> readAll() async => entries;
}
