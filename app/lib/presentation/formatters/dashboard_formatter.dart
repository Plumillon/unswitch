import 'package:unswitch_core/unswitch_core.dart';

import 'duration_formatter.dart';

/// One line of the load card: a signal, its value now, and its thresholds.
class SignalRow {
  final String title;
  final String value;
  final String detail;

  /// Which level this signal alone points to.
  final LoadLevel level;

  const SignalRow({
    required this.title,
    required this.value,
    required this.detail,
    required this.level,
  });
}

/// A figure of the Today section.
class TodayFigure {
  final String value;
  final String label;
  final String? note;

  const TodayFigure({required this.value, required this.label, this.note});
}

/// A waiting session in the dashboard: no running timer, the clock time it
/// started waiting.
class WaitingRow {
  final String title;
  final String detail;

  const WaitingRow({required this.title, required this.detail});
}

/// The words of the Now tab: the menu's figures, with their thresholds and
/// sources.
class DashboardFormatter {
  static const int _projectLength = 6;
  final DurationFormatter _format = const DurationFormatter();

  const DashboardFormatter();

  String levelName(LoadLevel level) => switch (level) {
    LoadLevel.steady => 'Steady',
    LoadLevel.stretched => 'Stretched',
    LoadLevel.overloaded => 'Overloaded',
  };

  String headline(LoadEntity? load) {
    if (load == null || !load.isMeaningful) return 'Too early to tell';
    return levelName(load.level);
  }

  String subtitle(LoadEntity? load) {
    if (load == null) return 'Reading your sessions…';
    final rules = load.settings;
    if (!load.isMeaningful) {
      return '${load.observed.inMinutes} of ${rules.minimumActiveMinutes} min '
          'of activity so far: nothing is said before that.';
    }
    final seen = load.observed.inMinutes.clamp(0, rules.windowMinutes);
    return 'Over the last $seen min (window: ${rules.windowMinutes} min).'
        '${load.level == LoadLevel.overloaded ? ' Slower is fine: agents can wait.' : ''}';
  }

  List<SignalRow> signals(LoadEntity load) {
    final rules = load.settings;
    final between = load.timeBetweenSwitches;
    final perHour = load.switchesPerHour;
    final gap = load.longestGap;
    return [
      SignalRow(
        title: 'Switches between sessions',
        value: '${perHour.toStringAsFixed(1)} an hour',
        detail: [
          '${load.switches} in ${load.observed.inMinutes} min'
              '${between == null ? '' : ', one every ${_minutes(between)}'}',
          'stretched above ${rules.stretchedSwitchesPerHour}, '
              'overloaded from ${rules.overloadedSwitchesPerHour}',
          'resuming a task takes 10 to 15 min (Parnin and Rugaber 2011)',
        ].join('\n'),
        level: perHour >= rules.overloadedSwitchesPerHour
            ? LoadLevel.overloaded
            : perHour > rules.stretchedSwitchesPerHour
            ? LoadLevel.stretched
            : LoadLevel.steady,
      ),
      SignalRow(
        title: 'Breaks',
        value: gap == null ? 'not yet known' : 'longest gap ${_minutes(gap)}',
        detail: [
          gap == null
              ? 'known after ${rules.windowMinutes} min of activity'
              : 'over the last ${rules.windowMinutes} min',
          'a break is ${rules.breakMinutes} min without a prompt',
          '5 to 10 min an hour of screen work (UK HSE)',
        ].join('\n'),
        level: load.signals.contains(LoadSignal.noBreak)
            ? LoadLevel.stretched
            : LoadLevel.steady,
      ),
      SignalRow(
        title: 'Sessions open',
        value: '${load.openSessions}',
        detail: [
          'stretched above ${rules.maxOpenSessions}',
          'working memory holds about 4 items (Cowan 2001)',
        ].join('\n'),
        level: load.signals.contains(LoadSignal.manySessions)
            ? LoadLevel.stretched
            : LoadLevel.steady,
      ),
    ];
  }

  String? excluded(LoadEntity? load) {
    if (load == null || load.excludedAgents.isEmpty) return null;
    return 'Switches counted without ${load.excludedAgents.join(', ')}: '
        'they cannot report your prompts.';
  }

  List<WaitingRow> waiting(WaitingQueueEntity? queue) => [
    for (final session in queue?.sessions ?? const <WaitingSessionEntity>[])
      WaitingRow(
        title: '${session.agent} · ${_project(session.project)}',
        detail:
            '${switch (session.reason) {
              WaitReason.needsInput => 'Needs a decision',
              WaitReason.done => 'Finished',
            }}, since ${_clock(session.since)}',
      ),
  ];

  List<TodayFigure> today(DailyReportEntity? report, PaceEntity? pace) {
    if (report == null) return const [];
    final latency = report.responseLatency.value;
    final sessions = report.concurrentSessions.value;
    return [
      TodayFigure(value: _format.duration(report.activeTime), label: 'Active'),
      TodayFigure(
        value: report.switchesPerHour.value == null
            ? '-'
            : report.switchesPerHour.value!.toStringAsFixed(1),
        label: 'Switches an hour',
        note: _partial(report.switchesPerHour),
      ),
      TodayFigure(
        value: '${report.decisions.value ?? '-'}',
        label: 'Decisions asked',
        note: _partial(report.decisions),
      ),
      TodayFigure(
        value: '${report.finished.value ?? '-'}',
        label: 'Finished turns',
        note: _partial(report.finished),
      ),
      TodayFigure(
        value: latency == null ? '-' : _minutes(latency.median),
        label: 'Response time, median',
        note: latency == null
            ? null
            : '90% within ${_minutes(latency.p90)}, ${latency.samples} answers'
                  '${_partial(report.responseLatency) == null ? '' : '. ${_partial(report.responseLatency)}'}',
      ),
      TodayFigure(
        value: sessions == null ? '-' : '${sessions.max}',
        label: 'Sessions at once, max',
        note: sessions == null
            ? _partial(report.concurrentSessions)
            : 'average ${sessions.average.toStringAsFixed(1)}'
                  '${_partial(report.concurrentSessions) == null ? '' : '. ${_partial(report.concurrentSessions)}'}',
      ),
      TodayFigure(
        value: report.fatigue == null ? '-' : '${report.fatigue} / 5',
        label: 'Fatigue',
        note: report.fatigue == null
            ? 'record it with: unswitch fatigue 1-5'
            : null,
      ),
    ];
  }

  String? _partial(MetricResultEntity<Object> result) =>
      result.quality == DataQuality.partial
      ? 'Without ${result.excludedAgents.join(', ')}'
      : null;

  String _project(String project) => project.length > _projectLength
      ? project.substring(0, _projectLength)
      : project;

  String _clock(DateTime time) {
    final local = time.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  /// Seconds under 2 minutes, where whole minutes would hide the pace.
  String _minutes(Duration duration) => duration < const Duration(minutes: 2)
      ? '${duration.inSeconds} s'
      : _format.duration(Duration(minutes: duration.inMinutes));
}
