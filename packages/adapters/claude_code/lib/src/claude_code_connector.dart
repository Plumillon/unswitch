import 'dart:convert';

import 'package:unswitch_core/adapter.dart';

import 'claude_code_adapter.dart';

/// Writes Unswitch's hooks into Claude Code's user settings. Hooks there reach
/// sessions already running: Claude Code's file watcher picks them up
/// (https://code.claude.com/docs/en/hooks), unlike plugin hooks.
class ClaudeCodeConnector implements AgentConnector {
  /// Ends every command Unswitch writes, so disconnecting removes exactly those.
  static const String marker = '# unswitch';

  /// Run in the background: Claude Code does not wait for them.
  static const List<String> _asyncEvents = [
    'SessionStart',
    'UserPromptSubmit',
    'Notification',
    'Stop',
    'PostToolUse',
    'PostToolUseFailure',
  ];

  /// Waited for (2 s at most), so the end is recorded before Claude Code exits.
  static const String _endEvent = 'SessionEnd';

  const ClaudeCodeConnector();

  @override
  String get agent => ClaudeCodeAdapter.agent;

  @override
  List<String> configurationFiles(
    Map<String, String> environment, {
    List<String> extraFolders = const [],
  }) {
    final home = environment['HOME'];
    final configDir = environment['CLAUDE_CONFIG_DIR'];
    final folders = <String>{
      if (home != null && home.isNotEmpty) '$home/.claude',
      if (configDir != null && configDir.isNotEmpty) configDir,
      ...extraFolders,
    };
    return [
      for (final folder in folders) '${_trimSlash(folder)}/settings.json',
    ];
  }

  @override
  bool isConnected(Map<String, Object?> configuration) =>
      _hooksOf(configuration).values
          .any((groups) => groups is List && groups.any(_groupHasOurs));

  @override
  Map<String, Object?> connected(
    Map<String, Object?> configuration, {
    required String ingestCommand,
  }) {
    final result = disconnected(configuration);
    final hooks = Map<String, Object?>.from(
      (result['hooks'] as Map<String, Object?>?) ?? {},
    );
    for (final event in [..._asyncEvents, _endEvent]) {
      hooks[event] = [
        ...((hooks[event] as List<Object?>?) ?? []),
        {
          'hooks': [
            {
              'type': 'command',
              'command': _command(ingestCommand, event),
              if (event == _endEvent) 'timeout': 2 else 'async': true,
            },
          ],
        },
      ];
    }
    return {...result, 'hooks': hooks};
  }

  @override
  Map<String, Object?> disconnected(Map<String, Object?> configuration) {
    final result = _copy(configuration);
    final hooks = result['hooks'];
    if (hooks is! Map<String, Object?>) return result;
    for (final event in hooks.keys.toList()) {
      final groups = hooks[event];
      if (groups is! List) continue;
      final kept = [for (final group in groups) ?_withoutOurs(group)];
      if (kept.isEmpty) {
        hooks.remove(event);
      } else {
        hooks[event] = kept;
      }
    }
    if (hooks.isEmpty) result.remove('hooks');
    return result;
  }

  /// Shell form: a missing or failing `unswitch` never shows in a session.
  String _command(String ingestCommand, String event) =>
      "'${ingestCommand.replaceAll("'", r"'\''")}' ingest $agent $event "
      '>/dev/null 2>&1 || true $marker';

  Map<String, Object?> _hooksOf(Map<String, Object?> configuration) {
    final hooks = configuration['hooks'];
    return hooks is Map<String, Object?> ? hooks : const {};
  }

  bool _groupHasOurs(Object? group) =>
      group is Map &&
      group['hooks'] is List &&
      (group['hooks'] as List).any(_isOurs);

  bool _isOurs(Object? hook) =>
      hook is Map &&
      hook['command'] is String &&
      (hook['command'] as String).trimRight().endsWith(marker);

  /// The group without Unswitch's hooks; null when nothing else was in it.
  Object? _withoutOurs(Object? group) {
    if (group is! Map || group['hooks'] is! List) return group;
    final hooks = (group['hooks'] as List).where((h) => !_isOurs(h)).toList();
    if (hooks.isEmpty) return null;
    return {...group, 'hooks': hooks};
  }

  Map<String, Object?> _copy(Map<String, Object?> json) =>
      jsonDecode(jsonEncode(json)) as Map<String, Object?>;

  String _trimSlash(String path) => path.length > 1 && path.endsWith('/')
      ? path.substring(0, path.length - 1)
      : path;
}
