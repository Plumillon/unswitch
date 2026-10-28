import 'dart:convert';

import 'package:unswitch_core/adapter.dart';

import 'cursor_adapter.dart';

/// Writes Unswitch's hooks into Cursor's user `hooks.json`
/// (https://cursor.com/docs/hooks): `{"version": 1, "hooks": {"event":
/// [{"command": ...}]}}`. "Cursor watches hooks config files and reloads
/// them automatically", so running sessions pick them up.
class CursorConnector implements AgentConnector {
  static const String marker = '# unswitch';

  static const List<String> _events = [
    'sessionStart',
    'sessionEnd',
    'beforeSubmitPrompt',
    'stop',
    'postToolUse',
    'postToolUseFailure',
  ];

  /// Its output decides whether the prompt goes through, and the docs give
  /// no default for empty output: it always answers `continue`.
  static const String _promptEvent = 'beforeSubmitPrompt';

  const CursorConnector();

  @override
  String get agent => CursorAdapter.agent;

  @override
  String? get afterConnecting => null;

  @override
  List<String> configurationFiles(
    Map<String, String> environment, {
    List<String> extraFolders = const [],
  }) {
    final home = environment['HOME'];
    return {
      if (home != null && home.isNotEmpty) '$home/.cursor',
      ...extraFolders,
    }.map(configurationFileIn).toList();
  }

  @override
  List<ConfigurationSearch> searchPatterns(Map<String, String> environment) =>
      const [];

  @override
  String configurationFileIn(String folder) =>
      '${folder.endsWith('/') ? folder.substring(0, folder.length - 1) : folder}/hooks.json';

  @override
  bool isConnected(Map<String, Object?> configuration) =>
      _ours(configuration).isNotEmpty;

  @override
  String? ingestCommandOf(Map<String, Object?> configuration) {
    for (final hook in _ours(configuration)) {
      final match = RegExp(r"^'((?:[^']|'\\'')*)'")
          .firstMatch(hook['command'] as String);
      return match?.group(1)?.replaceAll(r"'\''", "'");
    }
    return null;
  }

  @override
  Map<String, Object?> connected(
    Map<String, Object?> configuration, {
    required String ingestCommand,
  }) {
    final result = disconnected(configuration);
    final hooks = Map<String, Object?>.from(
      (result['hooks'] as Map<String, Object?>?) ?? {},
    );
    for (final event in _events) {
      hooks[event] = [
        ...((hooks[event] as List<Object?>?) ?? []),
        {'command': _command(ingestCommand, event), 'timeout': 5},
      ];
    }
    return {'version': 1, ...result, 'hooks': hooks};
  }

  @override
  Map<String, Object?> disconnected(Map<String, Object?> configuration) {
    final result =
        jsonDecode(jsonEncode(configuration)) as Map<String, Object?>;
    final hooks = result['hooks'];
    if (hooks is! Map<String, Object?>) return result;
    for (final event in hooks.keys.toList()) {
      final entries = hooks[event];
      if (entries is! List) continue;
      final kept = entries.where((e) => !_isOurs(e)).toList();
      if (kept.isEmpty) {
        hooks.remove(event);
      } else {
        hooks[event] = kept;
      }
    }
    if (hooks.isEmpty) result.remove('hooks');
    return result;
  }

  /// Shell form, output discarded: Cursor gets no chat warning.
  String _command(String ingestCommand, String event) {
    final quoted = "'${ingestCommand.replaceAll("'", r"'\''")}'";
    final ingest = '$quoted ingest $agent $event >/dev/null 2>&1';
    return event == _promptEvent
        ? '$ingest; echo \'{"continue":true}\' $marker'
        : '$ingest || true $marker';
  }

  List<Map<Object?, Object?>> _ours(Map<String, Object?> configuration) {
    final hooks = configuration['hooks'];
    if (hooks is! Map) return const [];
    return [
      for (final entries in hooks.values)
        if (entries is List)
          for (final entry in entries)
            if (_isOurs(entry)) entry as Map<Object?, Object?>,
    ];
  }

  bool _isOurs(Object? entry) =>
      entry is Map &&
      entry['command'] is String &&
      (entry['command'] as String).trimRight().endsWith(marker);
}
