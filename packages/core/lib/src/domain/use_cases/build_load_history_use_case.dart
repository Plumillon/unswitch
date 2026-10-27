import '../clock.dart';
import '../entities/agent_event_entity.dart';
import '../entities/event_type.dart';
import '../entities/load_entity.dart';
import '../entities/load_history_entity.dart';
import '../metrics/daily_report_builder.dart';
import '../metrics/load_assessor.dart';
import '../metrics/session_tracker.dart';
import '../repositories/agent_capabilities_repository.dart';
import '../repositories/event_repository.dart';
import '../repositories/load_settings_repository.dart';
import 'use_case.dart';

/// The load indicator replayed over the last [param] days (today included),
/// sampled every [sampleStep], with the person's current rules. Only samples
/// where the indicator had something to say count, so idle time is left out.
class BuildLoadHistoryUseCase extends FutureUseCase<int, LoadHistoryEntity> {
  static const Duration sampleStep = Duration(minutes: 5);

  final EventRepository _eventRepository;
  final LoadSettingsRepository _loadSettingsRepository;
  final AgentCapabilitiesRepository _agentCapabilitiesRepository;
  final Clock _clock;
  final LoadAssessor _assessor = const LoadAssessor();

  BuildLoadHistoryUseCase(
    super._logger,
    this._eventRepository,
    this._loadSettingsRepository,
    this._agentCapabilitiesRepository,
    this._clock,
  );

  @override
  Future<LoadHistoryEntity> call({required int param}) async {
    final settings = await _loadSettingsRepository.read();
    final switchingAgents = {
      for (final c in _agentCapabilitiesRepository.readAll())
        if (c.emits.contains(EventType.humanInput)) c.agent,
    };
    final now = _clock.now();
    final today = DailyReportBuilder.dayOf(now);
    final firstDay = DateTime(today.year, today.month, today.day - (param - 1));
    final events =
        await _eventRepository.readSince(
            firstDay.toUtc().subtract(SessionTracker.defaultStaleAfter),
          )
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final days = <DailyLoadEntity>[];
    for (var offset = 0; offset < param; offset++) {
      final day = DateTime(
        firstDay.year,
        firstDay.month,
        firstDay.day + offset,
      );
      final dayEnd = DateTime(day.year, day.month, day.day + 1);
      final timeByLevel = <LoadLevel, Duration>{};
      var run = Duration.zero;
      var longest = Duration.zero;
      for (
        var t = day;
        t.isBefore(dayEnd) && !t.isAfter(now);
        t = t.add(sampleStep)
      ) {
        final at = t.toUtc();
        final load = _assessor.assess(
          _between(events, at.subtract(SessionTracker.defaultStaleAfter), at),
          now: at,
          settings: settings,
          switchingAgents: switchingAgents,
        );
        if (!load.isMeaningful) {
          run = Duration.zero;
          continue;
        }
        timeByLevel[load.level] =
            (timeByLevel[load.level] ?? Duration.zero) + sampleStep;
        run = load.level == LoadLevel.overloaded
            ? run + sampleStep
            : Duration.zero;
        if (run > longest) longest = run;
      }
      days.add(
        DailyLoadEntity(
          day: day,
          timeByLevel: timeByLevel,
          longestOverloaded: longest,
        ),
      );
    }
    return LoadHistoryEntity(days);
  }

  /// Events in [from, to], by binary search in the sorted list.
  List<AgentEventEntity> _between(
    List<AgentEventEntity> sorted,
    DateTime from,
    DateTime to,
  ) => sorted.sublist(_firstAtOrAfter(sorted, from), _firstAfter(sorted, to));

  int _firstAtOrAfter(List<AgentEventEntity> sorted, DateTime time) {
    var low = 0, high = sorted.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (sorted[mid].timestamp.isBefore(time)) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  int _firstAfter(List<AgentEventEntity> sorted, DateTime time) {
    var low = 0, high = sorted.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (!sorted[mid].timestamp.isAfter(time)) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }
}
