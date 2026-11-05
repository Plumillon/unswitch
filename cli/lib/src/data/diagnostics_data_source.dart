import 'dart:convert';
import 'dart:io';

import 'package:unswitch_core/data.dart';

/// `unswitch diagnose`: lets a tester show how an agent reports prompts,
/// without any message text. While on, each hook's time, event, field names
/// and a few ID and label values are noted, with the session's transcript
/// path; the report merges them with the structure of the transcript lines
/// of the same period. Never the prompt, a message or a tool's content.
class DiagnosticsDataSource {
  /// Hook fields whose values are shown: IDs, counters and short labels.
  static const Set<String> _hookValues = {
    'hook_event_name',
    'session_id',
    'conversation_id',
    'generation_id',
    'turn_id',
    'prompt_id',
    'agent_id',
    'agent_type',
    'source',
    'reason',
    'status',
    'loop_count',
    'is_background_agent',
    'composer_mode',
    'permission_mode',
    'notification_type',
    'cursor_version',
  };

  /// Transcript keys whose short label values are shown, at any depth.
  static const Set<String> _labelKeys = {
    'type',
    'role',
    'kind',
    'source',
    'subtype',
    'commandMode',
    'promptSource',
    'mode',
    'author',
    'sender',
    'producer',
    'operation',
  };

  static final RegExp _label = RegExp(r'^[A-Za-z][A-Za-z0-9_.:\-]{0,39}$');

  final Directory _folder;

  DiagnosticsDataSource(Directory dataFolder)
    : _folder = Directory('${dataFolder.path}/diagnose');

  File get _flag => File('${_folder.path}/on');
  File get _hooks => File('${_folder.path}/hooks.jsonl');
  File get _transcripts => File('${_folder.path}/transcripts.json');

  bool get isOn => _flag.existsSync();

  void start() {
    _folder.createSync(recursive: true);
    _flag.writeAsStringSync(DateTime.now().toUtc().toIso8601String());
  }

  /// Turns it off and deletes everything it noted.
  void stop() {
    if (_folder.existsSync()) _folder.deleteSync(recursive: true);
  }

  /// Notes one hook call. Never throws: a hook must not fail.
  void noteHook(String agent, String event, String payload) {
    try {
      final json = jsonDecode(payload);
      if (json is! Map<String, Object?>) return;
      _hooks.writeAsStringSync(
        '${jsonEncode({
          'ts': DateTime.now().toUtc().toIso8601String(),
          'agent': agent,
          'event': event,
          'fields': json.keys.toList()..sort(),
          'values': {for (final key in _hookValues) key: ?_shown(json[key])},
        })}\n',
        mode: FileMode.append,
      );
      final path = json['transcript_path'];
      final session =
          json['session_id'] ?? json['conversation_id'] ?? 'unknown';
      if (path is String && path.isNotEmpty) {
        final known = _readTranscripts()..['$agent $session'] = path;
        _transcripts.writeAsStringSync(jsonEncode(known));
      }
    } catch (_) {}
  }

  /// The tester's report: hook calls and transcript line structure, in time
  /// order, without any text.
  String report() {
    if (!isOn) {
      return 'Diagnosis is off: run `unswitch diagnose start` first.\n';
    }
    final since = DateTime.tryParse(_flag.readAsStringSync()) ?? DateTime(2000);
    final rows = <(DateTime?, String)>[];
    if (_hooks.existsSync()) {
      for (final line in _hooks.readAsLinesSync()) {
        final json = jsonDecode(line) as Map<String, Object?>;
        rows.add((
          DateTime.tryParse('${json['ts']}'),
          'HOOK ${json['agent']} ${json['event']} '
              'values=${jsonEncode(json['values'])} fields=${(json['fields'] as List).join(',')}',
        ));
      }
    }
    // Lines without a time cannot be placed in the period: counted by kind.
    final untimed = <String, int>{};
    for (final MapEntry(key: session, value: path)
        in _readTranscripts().entries) {
      final file = File(path);
      if (!file.existsSync()) continue;
      for (final line in file.readAsLinesSync()) {
        final (time, shape) = _shape(line);
        if (time == null) {
          final kind = '$session: $shape';
          untimed[kind] = (untimed[kind] ?? 0) + 1;
        } else if (!time.isBefore(since)) {
          rows.add((time, 'LINE $session: $shape'));
        }
      }
    }
    rows.sort((a, b) => (a.$1 ?? since).compareTo(b.$1 ?? since));
    final out = StringBuffer()
      ..writeln('unswitch diagnose report (no message text)')
      ..writeln('since ${since.toIso8601String()}');
    String at(DateTime? time) => time?.toUtc().toIso8601String() ?? '-';
    // Identical lines in a row are one entry: first and last time, ×count.
    for (var i = 0; i < rows.length;) {
      var j = i + 1;
      while (j < rows.length && rows[j].$2 == rows[i].$2) {
        j++;
      }
      final count = j - i;
      out.writeln(
        count == 1
            ? '${at(rows[i].$1)}  ${rows[i].$2}'
            : '${at(rows[i].$1)} to ${at(rows[j - 1].$1)}  ${rows[i].$2} ×$count',
      );
      i = j;
    }
    if (untimed.isNotEmpty) {
      out.writeln('Transcript lines without a time, by kind (whole file):');
      for (final MapEntry(key: kind, value: count) in untimed.entries) {
        out.writeln('$count × $kind');
      }
    }
    return out.toString();
  }

  /// A line's time and structure: its keys, and short label values.
  (DateTime?, String) _shape(String line) {
    Object? json;
    try {
      json = jsonDecode(line);
    } on FormatException {
      // Plain text: only a leading `name:` tag, if any.
      final tag = RegExp(r'^\s*([A-Za-z_]{1,20}):').firstMatch(line)?.group(1);
      return (null, 'text${tag == null ? '' : ' tag=$tag'}');
    }
    if (json is! Map<String, Object?>) return (null, 'not an object');
    final labels = <String>[];
    void walk(Object? node, String path, int depth) {
      if (depth > 3 || node is! Map) return;
      for (final MapEntry(:key, :value) in node.entries) {
        final at = path.isEmpty ? '$key' : '$path.$key';
        if (_labelKeys.contains(key) &&
            value is String &&
            _label.hasMatch(value)) {
          labels.add('$at=$value');
        } else if (value is Map) {
          walk(value, at, depth + 1);
        }
      }
    }

    walk(json, '', 0);
    final time = DateTime.tryParse('${json['timestamp'] ?? json['ts'] ?? ''}');
    return (
      time,
      '${labels.join(' ')} keys=${(json.keys.toList()..sort()).join(',')}',
    );
  }

  Object? _shown(Object? value) => switch (value) {
    final int v => v,
    final bool v => v,
    final String v
        when _label.hasMatch(v) || RegExp(r'^[0-9a-f-]{8,64}$').hasMatch(v) =>
      v,
    _ => null,
  };

  Map<String, String> _readTranscripts() {
    if (!_transcripts.existsSync()) return {};
    try {
      final json = jsonDecode(_transcripts.readAsStringSync());
      return json is Map
          ? {for (final e in json.entries) '${e.key}': '${e.value}'}
          : {};
    } on FormatException {
      return {};
    }
  }
}

/// Standard input, noted for the diagnosis on the way through.
class DiagnosingStdinDataSource extends StdinDataSource {
  final DiagnosticsDataSource _diagnostics;
  final String _agent;
  final String _event;

  DiagnosingStdinDataSource(this._diagnostics, this._agent, this._event);

  @override
  Future<String> readAll() async {
    final payload = await super.readAll();
    _diagnostics.noteHook(_agent, _event, payload);
    return payload;
  }
}
