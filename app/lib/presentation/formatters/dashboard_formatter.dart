import 'package:unswitch_core/unswitch_core.dart';

import 'duration_formatter.dart';

/// A stretch of a scale and the level it stands for.
class ScaleZone {
  final double from;
  final double to;
  final LoadLevel level;

  const ScaleZone(this.from, this.to, this.level);
}

/// A threshold mark under a scale.
class ScaleTick {
  final double at;
  final String label;

  const ScaleTick(this.at, this.label);
}

/// A signal drawn as a line from 0 to [max]: coloured zones, threshold
/// marks, and a dot at [value] (none while unknown).
class SignalScale {
  final double? value;
  final double max;
  final List<ScaleZone> zones;
  final List<ScaleTick> ticks;

  const SignalScale({
    required this.value,
    required this.max,
    required this.zones,
    required this.ticks,
  });
}

/// One line of the load card: a signal, its value now, and its thresholds.
class SignalRow {
  final String title;

  /// What the signal counts, in plain words: always shown.
  final String definition;
  final String value;
  final String detail;

  /// The signal this row shows, for its "Why?".
  final LoadSignal signal;

  final SignalScale scale;

  /// Which level this signal alone points to.
  final LoadLevel level;

  const SignalRow({
    required this.title,
    required this.definition,
    required this.value,
    required this.detail,
    required this.signal,
    required this.scale,
    required this.level,
  });
}

/// A figure of the Today section.
class TodayFigure {
  final String value;
  final String label;
  final String? note;

  /// The person can set it by clicking (fatigue).
  final bool editable;

  const TodayFigure({
    required this.value,
    required this.label,
    this.note,
    this.editable = false,
  });
}

/// The words of the Now tab: the menu's figures, with their thresholds and
/// sources.
class DashboardFormatter {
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
    return 'Your attention load, from your prompts of the last $seen min.';
  }

  List<SignalRow> signals(LoadEntity load) {
    final rules = load.settings;
    final between = load.timeBetweenSwitches;
    final perHour = load.switchesPerHour;
    final gap = load.longestGap;
    return [
      SignalRow(
        title: 'Switches between sessions',
        definition: 'A prompt sent in a different session than your last one.',
        signal: LoadSignal.fastSwitching,
        scale: _scale(
          value: perHour,
          thresholds: [
            (rules.stretchedSwitchesPerHour.toDouble(), LoadLevel.stretched),
            (rules.overloadedSwitchesPerHour.toDouble(), LoadLevel.overloaded),
          ],
        ),
        value: '${perHour.toStringAsFixed(1)} an hour',
        detail: [
          '${load.switches} in ${load.observed.inMinutes} min'
              '${between == null ? '' : ', one every ${_minutes(between)}'}',
          'stretched above ${rules.stretchedSwitchesPerHour}, '
              'overloaded from ${rules.overloadedSwitchesPerHour}',
        ].join('\n'),
        level: perHour >= rules.overloadedSwitchesPerHour
            ? LoadLevel.overloaded
            : perHour > rules.stretchedSwitchesPerHour
            ? LoadLevel.stretched
            : LoadLevel.steady,
      ),
      SignalRow(
        title: 'Breaks',
        definition:
            'Longest time without sending a prompt. '
            '${rules.breakMinutes} min or more is a break.',
        signal: LoadSignal.noBreak,
        // Longer is calmer: the stretched zone is the short gaps, on the left.
        scale: SignalScale(
          // A longer gap sits at the end: past it, longer changes nothing.
          value: gap == null
              ? null
              : (gap.inSeconds / 60).clamp(0, _breakMax(rules)).toDouble(),
          max: _breakMax(rules),
          zones: [
            ScaleZone(0, rules.breakMinutes.toDouble(), LoadLevel.stretched),
            ScaleZone(
              rules.breakMinutes.toDouble(),
              _breakMax(rules),
              LoadLevel.steady,
            ),
          ],
          ticks: [
            ScaleTick(
              rules.breakMinutes.toDouble(),
              '${rules.breakMinutes} min',
            ),
          ],
        ),
        value: gap == null ? 'not yet known' : 'longest ${_minutes(gap)}',
        detail: [
          gap == null
              ? 'known after ${rules.windowMinutes} min of activity'
              : 'over the last ${rules.windowMinutes} min',
          'a break is ${rules.breakMinutes} min without a prompt',
        ].join('\n'),
        level: load.signals.contains(LoadSignal.noBreak)
            ? LoadLevel.stretched
            : LoadLevel.steady,
      ),
      SignalRow(
        title: 'Sessions open',
        definition: 'Agent sessions started and not closed yet.',
        signal: LoadSignal.manySessions,
        scale: _scale(
          value: load.openSessions.toDouble(),
          thresholds: [(rules.maxOpenSessions.toDouble(), LoadLevel.stretched)],
        ),
        value: '${load.openSessions}',
        detail: ['stretched above ${rules.maxOpenSessions}'].join('\n'),
        level: load.signals.contains(LoadSignal.manySessions)
            ? LoadLevel.stretched
            : LoadLevel.steady,
      ),
    ];
  }

  /// Zones from 0, a new level at each threshold, with room past the last
  /// one (and past the value, so the dot always fits).
  SignalScale _scale({
    required double value,
    required List<(double, LoadLevel)> thresholds,
  }) {
    final last = thresholds.last.$1;
    final max = [last * 1.5, value * 1.1].reduce((a, b) => a > b ? a : b);
    var from = 0.0;
    var level = LoadLevel.steady;
    final zones = <ScaleZone>[];
    for (final (at, next) in thresholds) {
      zones.add(ScaleZone(from, at, level));
      from = at;
      level = next;
    }
    zones.add(ScaleZone(from, max, level));
    return SignalScale(
      value: value,
      max: max,
      zones: zones,
      ticks: [for (final (at, _) in thresholds) ScaleTick(at, _number(at))],
    );
  }

  double _breakMax(LoadSettingsEntity rules) => rules.breakMinutes * 3.0;

  String _number(double value) => value == value.roundToDouble()
      ? '${value.round()}'
      : value.toStringAsFixed(1);

  /// The prompt rate: a plain figure, with no scale since no study gives it
  /// a threshold.
  ({String value, String detail}) prompts(LoadEntity load) => (
    value: '${load.promptsPerHour.toStringAsFixed(1)} an hour',
    detail:
        '${load.prompts} typed in the last ${load.observed.inMinutes} min, '
        'all agents. No threshold: no study gives one.',
  );

  String? excluded(LoadEntity? load) {
    if (load == null || load.excludedAgents.isEmpty) return null;
    return 'Switches and prompts counted without '
        '${load.excludedAgents.join(', ')}: they cannot report your prompts.';
  }

  List<TodayFigure> today(DailyReportEntity? report, PaceEntity? pace) {
    if (report == null) return const [];
    final latency = report.responseLatency.value;
    final sessions = report.concurrentSessions.value;
    return [
      TodayFigure(value: _format.duration(report.activeTime), label: 'Active'),
      TodayFigure(
        value: '${report.prompts.value ?? '-'}',
        label: 'Prompts sent',
        note: _partial(report.prompts),
      ),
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
            ? 'click to record, any day'
            : 'click to change, any day',
        editable: true,
      ),
    ];
  }

  String? _partial(MetricResultEntity<Object> result) =>
      result.quality == DataQuality.partial
      ? 'Without ${result.excludedAgents.join(', ')}'
      : null;

  /// Seconds under 2 minutes, where whole minutes would hide the pace.
  String _minutes(Duration duration) => duration < const Duration(minutes: 2)
      ? '${duration.inSeconds} s'
      : _format.duration(Duration(minutes: duration.inMinutes));
}
