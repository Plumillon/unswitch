import 'dart:async';

import '../clock.dart';
import '../entities/metric_result_entity.dart';
import '../entities/waiting_session_entity.dart';
import '../metrics/session_tracker.dart';
import '../repositories/agent_capabilities_repository.dart';
import '../repositories/event_repository.dart';
import 'use_case.dart';

/// The waiting queue, emitted again on every new event and every [tick] (so
/// stale waits drop out even when nothing happens). [param] is how long a
/// silent session stays in the queue.
class WatchWaitingQueueUseCase
    extends StreamUseCase<Duration, WaitingQueueEntity> {
  final EventRepository _eventRepository;
  final AgentCapabilitiesRepository _agentCapabilitiesRepository;
  final Clock _clock;
  final Duration tick;

  WatchWaitingQueueUseCase(
    super._logger,
    this._eventRepository,
    this._agentCapabilitiesRepository,
    this._clock, {
    this.tick = const Duration(minutes: 1),
  });

  @override
  Stream<WaitingQueueEntity> call({required Duration param}) {
    final queue = SessionTracker(staleAfter: param);
    final tracked = {
      for (final c in _agentCapabilitiesRepository.readAll())
        if (SessionTracker.requirement.isMetBy(c.emits)) c.agent,
    };

    WaitingQueueEntity snapshot() {
      final now = _clock.now().toUtc();
      final excluded = queue.activeAgentsAt(now).difference(tracked).toList()
        ..sort();
      return WaitingQueueEntity(
        sessions: queue.waitingAt(now, tracked),
        quality: excluded.isEmpty ? DataQuality.complete : DataQuality.partial,
        excludedAgents: excluded,
        asOf: now,
      );
    }

    late final StreamController<WaitingQueueEntity> controller;
    StreamSubscription<Object>? events;
    Timer? timer;
    controller = StreamController<WaitingQueueEntity>(
      onListen: () {
        controller.add(snapshot());
        events = _eventRepository.watch().listen((event) {
          queue.add(event);
          controller.add(snapshot());
        }, onError: controller.addError);
        timer = Timer.periodic(tick, (_) => controller.add(snapshot()));
      },
      onCancel: () async {
        timer?.cancel();
        await events?.cancel();
      },
    );
    return controller.stream;
  }
}
