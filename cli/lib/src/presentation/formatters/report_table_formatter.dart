import 'package:unswitch_core/unswitch_core.dart';

/// Renders daily reports as a plain text table. A partial value is suffixed
/// with `*` and the agents it leaves out are listed under the table.
class ReportTableFormatter {
  static const List<String> _headers = [
    'Day',
    'Active',
    'Prompts',
    'Switches/h',
    'Latency p50',
    'Latency p90',
    'Sessions max',
    'Sessions avg',
    'Decisions',
    'Finished',
    'Fatigue',
  ];
  static const String _blank = '-';

  const ReportTableFormatter();

  String format(List<DailyReportEntity> reports, {required bool byAgent}) {
    final rows = <List<String>>[];
    final notes = <String>[];
    for (final report in reports) {
      final day = _day(report.day);
      rows.add([
        day,
        report.activeAgents.isEmpty ? _blank : _duration(report.activeTime),
        _cell(report.prompts, (v) => '$v'),
        ..._metrics(
          report.switchesPerHour,
          report.responseLatency,
          report.concurrentSessions,
        ),
        _cell(report.decisions, (v) => '$v'),
        _cell(report.finished, (v) => '$v'),
        report.fatigue?.toString() ?? _blank,
      ]);
      notes.addAll(
        _notes(day, {
          'switches/h': report.switchesPerHour,
          'latency': report.responseLatency,
          'sessions': report.concurrentSessions,
          'prompts': report.prompts,
          'decisions': report.decisions,
          'finished': report.finished,
        }),
      );
      if (!byAgent) continue;
      for (final agent in report.byAgent) {
        rows.add([
          '  ${agent.agent}',
          '',
          _cell(agent.prompts, (v) => '$v'),
          ..._metrics(
            agent.switchesPerHour,
            agent.responseLatency,
            agent.concurrentSessions,
          ),
          _cell(agent.decisions, (v) => '$v'),
          _cell(agent.finished, (v) => '$v'),
          '',
        ]);
      }
    }
    final buffer = StringBuffer()..write(_table(rows));
    if (notes.isNotEmpty) {
      buffer.writeln();
      buffer.writeln(
        '* partial, computed without agents that lack the events it needs:',
      );
      notes.forEach(buffer.writeln);
    }
    return buffer.toString();
  }

  List<String> _metrics(
    MetricResultEntity<double> switches,
    MetricResultEntity<LatencyEntity> latency,
    MetricResultEntity<ConcurrencyEntity> concurrency,
  ) => [
    _cell(switches, (v) => v.toStringAsFixed(1)),
    _cell(latency, (v) => _duration(v.median)),
    _cell(latency, (v) => _duration(v.p90)),
    _cell(concurrency, (v) => '${v.max}'),
    _cell(concurrency, (v) => v.average.toStringAsFixed(1)),
  ];

  String _cell<T>(MetricResultEntity<T> result, String Function(T) show) {
    final value = result.value;
    final text = value == null ? _blank : show(value);
    return result.quality == DataQuality.partial ? '$text*' : text;
  }

  Iterable<String> _notes(
    String day,
    Map<String, MetricResultEntity<Object>> metrics,
  ) sync* {
    for (final MapEntry(key: name, value: result) in metrics.entries) {
      if (result.quality == DataQuality.partial) {
        yield '  $day $name: without ${result.excludedAgents.join(', ')}';
      }
    }
  }

  String _table(List<List<String>> rows) {
    final all = [_headers, ...rows];
    final widths = [
      for (var column = 0; column < _headers.length; column++)
        all.map((row) => row[column].length).reduce((a, b) => a > b ? a : b),
    ];
    String line(List<String> row) => [
      for (var column = 0; column < row.length; column++)
        column == 0
            ? row[column].padRight(widths[column])
            : row[column].padLeft(widths[column]),
    ].join('  ').trimRight();

    final buffer = StringBuffer()
      ..writeln(line(_headers))
      ..writeln(widths.map((width) => '-' * width).join('  '));
    rows.map(line).forEach(buffer.writeln);
    return buffer.toString();
  }

  String _day(DateTime day) =>
      '${day.year}-${_two(day.month)}-${_two(day.day)}';

  String _duration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h${_two(duration.inMinutes % 60)}';
    }
    if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m${_two(duration.inSeconds % 60)}';
    }
    return '${duration.inSeconds}s';
  }

  String _two(int value) => value.toString().padLeft(2, '0');
}
