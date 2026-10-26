import '../clock.dart';
import '../entities/daily_report_entity.dart';
import '../metrics/daily_report_builder.dart';
import '../repositories/agent_capabilities_repository.dart';
import '../repositories/event_repository.dart';
import '../repositories/fatigue_repository.dart';
import 'use_case.dart';

/// One report per local calendar day, for the last [param] days including
/// today, oldest first.
class BuildDailyReportsUseCase
    extends FutureUseCase<int, List<DailyReportEntity>> {
  final EventRepository _eventRepository;
  final FatigueRepository _fatigueRepository;
  final AgentCapabilitiesRepository _agentCapabilitiesRepository;
  final Clock _clock;
  final DailyReportBuilder _builder = const DailyReportBuilder();

  BuildDailyReportsUseCase(
    super._logger,
    this._eventRepository,
    this._fatigueRepository,
    this._agentCapabilitiesRepository,
    this._clock,
  );

  @override
  Future<List<DailyReportEntity>> call({required int param}) async {
    final events = await _eventRepository.readAll();
    final fatigue = await _fatigueRepository.readAll();
    final capabilities = {
      for (final c in _agentCapabilitiesRepository.readAll()) c.agent: c,
    };

    final now = _clock.now();
    final today = DailyReportBuilder.dayOf(now);
    return [
      for (var offset = param - 1; offset >= 0; offset--)
        _builder.build(
          DateTime(today.year, today.month, today.day - offset),
          events,
          fatigue,
          capabilities,
          now: now,
        ),
    ];
  }
}
