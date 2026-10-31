import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_app/core/di/use_case_providers.dart';
import 'package:unswitch_app/presentation/notifiers/attention_notifier.dart';
import 'package:unswitch_core/unswitch_core.dart';

class _SilentLogger implements Logger {
  @override
  void info(String message) {}
  @override
  void error(Object error, [StackTrace? stackTrace]) {}
}

class _UnusedEvents implements EventRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _UnusedCapabilities implements AgentCapabilitiesRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _UnusedClock implements Clock {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakeQueue extends WatchWaitingQueueUseCase {
  final StreamController<WaitingQueueEntity> controller = StreamController();
  _FakeQueue()
    : super(
        _SilentLogger(),
        _UnusedEvents(),
        _UnusedCapabilities(),
        _UnusedClock(),
      );
  @override
  Stream<WaitingQueueEntity> call({required Duration param}) =>
      controller.stream;
}

class _FakePace extends WatchTodayPaceUseCase {
  final StreamController<PaceEntity> controller = StreamController();
  _FakePace()
    : super(
        _SilentLogger(),
        _UnusedEvents(),
        _UnusedCapabilities(),
        _UnusedClock(),
      );
  @override
  Stream<PaceEntity> call({required Duration param}) => controller.stream;
}

void main() {
  test(
    'keeps the latest queue and pace together, and survives a read error',
    () async {
      final queueUseCase = _FakeQueue();
      final paceUseCase = _FakePace();
      final container = ProviderContainer.test(
        overrides: [
          watchWaitingQueueUseCaseProvider.overrideWithValue(queueUseCase),
          watchTodayPaceUseCaseProvider.overrideWithValue(paceUseCase),
        ],
      );
      container.listen(attentionNotifierProvider, (_, _) {});

      final queue = WaitingQueueEntity(
        sessions: const [],
        quality: DataQuality.complete,
        excludedAgents: const [],
        asOf: DateTime.utc(2026),
      );
      const pace = PaceEntity(
        activeTime: Duration(hours: 1),
        switchesPerHour: MetricResultEntity.complete(2),
        openSessions: 1,
        prompts: MetricResultEntity.complete(12),
        decisions: MetricResultEntity.complete(0),
      );
      queueUseCase.controller.add(queue);
      paceUseCase.controller.add(pace);
      await pumpEventQueue();

      expect(container.read(attentionNotifierProvider).queue, same(queue));
      expect(container.read(attentionNotifierProvider).pace, same(pace));

      queueUseCase.controller.addError(StateError('unreadable'));
      await pumpEventQueue();
      expect(container.read(attentionNotifierProvider).queue, same(queue));
    },
  );
}
