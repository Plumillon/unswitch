import 'dart:async';

import '../clock.dart';
import '../entities/agent_event_entity.dart';
import '../entities/pace_entity.dart';
import '../metrics/daily_report_builder.dart';
import '../metrics/session_tracker.dart';
import '../repositories/agent_capabilities_repository.dart';
import '../repositories/event_repository.dart';
import 'use_case.dart';

/// Today's pace, emitted again on every new event and every [tick]. [param]
/// is how long a silent session still counts as open.
class WatchTodayPaceUseCase extends StreamUseCase<Duration, PaceEntity> {
  final EventRepository _eventRepository;
  final AgentCapabilitiesRepository _agentCapabilitiesRepository;
  final Clock _clock;
  final Duration tick;
  final DailyReportBuilder _builder = const DailyReportBuilder();

  WatchTodayPaceUseCase(
    super._logger,
    this._eventRepository,
    this._agentCapabilitiesRepository,
    this._clock, {
    this.tick = const Duration(minutes: 1),
  });

  @override
  Stream<PaceEntity> call({required Duration param}) {
    final capabilities = {
      for (final c in _agentCapabilitiesRepository.readAll()) c.agent: c,
    };
    final today = <AgentEventEntity>[];
    final sessions = SessionTracker(staleAfter: param);

    PaceEntity snapshot() {
      final now = _clock.now();
      final day = DailyReportBuilder.dayOf(now);
      today.removeWhere((e) => DailyReportBuilder.dayOf(e.timestamp) != day);
      final report = _builder.build(
        day,
        today,
        const [],
        capabilities,
        now: now,
      );
      return PaceEntity(
        activeTime: report.activeTime,
        switchesPerHour: report.switchesPerHour,
        openSessions: sessions.openSessionsAt(now.toUtc()),
        prompts: report.prompts,
        decisions: report.decisions,
      );
    }

    late final StreamController<PaceEntity> controller;
    StreamSubscription<AgentEventEntity>? events;
    Timer? timer;
    controller = StreamController<PaceEntity>(
      onListen: () {
        controller.add(snapshot());
        events = _eventRepository.watch().listen((event) {
          sessions.add(event);
          if (DailyReportBuilder.dayOf(event.timestamp) ==
              DailyReportBuilder.dayOf(_clock.now())) {
            today.add(event);
          }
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
