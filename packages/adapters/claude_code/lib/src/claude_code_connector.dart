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
    'Notification',
    'Stop',
    'PostToolUse',
    'PostToolUseFailure',
  ];

  /// Waited for (2 s at most), so the end is recorded before Claude Code exits.
  static const String _endEvent = 'SessionEnd';

  /// Waited for (5 s at most), and its output kept: it may carry a warning
  /// for the person (`systemMessage`).
  static const String _promptEvent = 'UserPromptSubmit';

  const ClaudeCodeConnector();

  @override
  String get agent => ClaudeCodeAdapter.agent;

  @override
  String? get afterConnecting => null;

  /// Claude Code's own files: its settings, or its per-project history.
  static const List<String> _markers = ['settings.json', 'projects'];

  /// Where tools and habits keep extra Claude Code configurations
  /// (`CLAUDE_CONFIG_DIR`), checked on 2026-10-27. Tools that run Claude
  /// Code with `~/.claude` (Conductor, Claude Squad, Vibe Kanban, Jean,
  /// Sculptor locally) need nothing here.
  @override
  List<ConfigurationSearch> searchPatterns(Map<String, String> environment) {
    final home = environment['HOME'];
    if (home == null || home.isEmpty) return const [];
    return [
      // Orca, one per account (src/main/claude-accounts/claude-profile-paths.ts).
      ConfigurationSearch(
        '$home/Library/Application Support/orca/claude-profiles/*/home',
        markers: _markers,
      ),
      // Aperant, extra accounts (apps/desktop/src/main/claude-profile/profile-utils.ts).
      ConfigurationSearch('$home/.claude-profiles/*', markers: _markers),
      // CCS (https://docs.ccs.kaitran.ca/providers/concepts/claude-accounts);
      // its settings.json is often a link to ~/.claude/settings.json.
      ConfigurationSearch('$home/.ccs/instances/*', markers: _markers),
      // A habit, not a tool: one folder per account next to ~/.claude
      // (~/.claude-work). Stricter markers, so tools' own folders such as
      // ~/.claude-squad are not mistaken for one.
      ConfigurationSearch(
        '$home/.claude-*',
        markers: const ['settings.json', '.claude.json'],
      ),
    ];
  }

  @override
  String configurationFileIn(String folder) =>
      '${_trimSlash(folder)}/settings.json';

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
    return [for (final folder in folders) configurationFileIn(folder)];
  }

  @override
  bool isConnected(Map<String, Object?> configuration) =>
      _hooksOf(configuration).values
          .any((groups) => groups is List && groups.any(_groupHasOurs));

  /// The path inside the first Unswitch hook's command: it is always written
  /// first, single-quoted, by [_command].
  @override
  String? ingestCommandOf(Map<String, Object?> configuration) {
    for (final groups in _hooksOf(configuration).values) {
      if (groups is! List) continue;
      for (final group in groups) {
        if (group is! Map || group['hooks'] is! List) continue;
        for (final hook in group['hooks'] as List) {
          if (!_isOurs(hook)) continue;
          final command = (hook as Map)['command'] as String;
          final match = RegExp(r"^'((?:[^']|'\\'')*)'").firstMatch(command);
          return match?.group(1)?.replaceAll(r"'\''", "'");
        }
      }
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
    for (final event in [..._asyncEvents, _endEvent, _promptEvent]) {
      hooks[event] = [
        ...((hooks[event] as List<Object?>?) ?? []),
        {
          'hooks': [
            {
              'type': 'command',
              'command': _command(ingestCommand, event),
              if (event == _endEvent)
                'timeout': 2
              else if (event == _promptEvent)
                'timeout': 5
              else
                'async': true,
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
  /// Only the prompt hook keeps stdout, where a warning may be printed.
  String _command(String ingestCommand, String event) {
    final quoted = "'${ingestCommand.replaceAll("'", r"'\''")}'";
    final output = event == _promptEvent ? '2>/dev/null' : '>/dev/null 2>&1';
    return '$quoted ingest $agent $event $output || true $marker';
  }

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
