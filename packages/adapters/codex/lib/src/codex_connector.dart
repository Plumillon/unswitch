import 'dart:convert';

import 'package:unswitch_core/adapter.dart';

import 'codex_adapter.dart';

/// Writes Unswitch's hooks into Codex's user `hooks.json`
/// (https://learn.chatgpt.com/docs/hooks). Codex runs a new hook only after
/// the person trusts it in `/hooks`: Unswitch never writes that trust.
/// Hooks are appended after existing ones, because Codex records trust by
/// position: inserting first would make the person review them again.
class CodexConnector implements AgentConnector {
  static const String marker = '# unswitch';

  static const List<String> _asyncEvents = [
    'SessionStart',
    'PermissionRequest',
    'Stop',
    'PostToolUse',
  ];

  /// Waited for: its output may carry a warning (`systemMessage`).
  static const String _promptEvent = 'UserPromptSubmit';

  /// "SessionEnd and Interrupt use 1 second by default and support up to 3".
  static const String _endEvent = 'SessionEnd';

  const CodexConnector();

  @override
  String get agent => CodexAdapter.agent;

  /// Codex runs a new hook only once trusted, and Unswitch never writes
  /// that trust.
  @override
  String? get afterConnecting =>
      'In Codex, open /hooks and trust the Unswitch hooks once';

  @override
  List<String> configurationFiles(
    Map<String, String> environment, {
    List<String> extraFolders = const [],
  }) {
    final home = environment['HOME'];
    final codexHome = environment['CODEX_HOME'];
    return {
      if (home != null && home.isNotEmpty) '$home/.codex',
      if (codexHome != null && codexHome.isNotEmpty) codexHome,
      ...extraFolders,
    }.map(configurationFileIn).toList();
  }

  /// Orca keeps one Codex home per account (stablyai/orca
  /// `src/main/codex-accounts/codex-managed-home-path.ts`).
  @override
  List<ConfigurationSearch> searchPatterns(Map<String, String> environment) {
    final home = environment['HOME'];
    if (home == null || home.isEmpty) return const [];
    return [
      ConfigurationSearch(
        '$home/Library/Application Support/orca/codex-accounts/*/home',
        markers: const ['config.toml', '.orca-managed-home'],
      ),
    ];
  }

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
    for (final event in [..._asyncEvents, _promptEvent, _endEvent]) {
      hooks[event] = [
        ...((hooks[event] as List<Object?>?) ?? []),
        {
          'hooks': [
            {
              'type': 'command',
              'command': _command(ingestCommand, event),
              if (event == _endEvent)
                'timeout': 3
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
    final result =
        jsonDecode(jsonEncode(configuration)) as Map<String, Object?>;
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

  /// Shell form. Only the prompt hook keeps stdout, where a warning may be
  /// printed: plain text there would become model context, so `unswitch`
  /// prints JSON or nothing.
  String _command(String ingestCommand, String event) {
    final quoted = "'${ingestCommand.replaceAll("'", r"'\''")}'";
    final output = event == _promptEvent ? '2>/dev/null' : '>/dev/null 2>&1';
    return '$quoted ingest $agent $event $output || true $marker';
  }

  List<Map<Object?, Object?>> _ours(Map<String, Object?> configuration) {
    final hooks = configuration['hooks'];
    if (hooks is! Map) return const [];
    return [
      for (final groups in hooks.values)
        if (groups is List)
          for (final group in groups)
            if (group is Map && group['hooks'] is List)
              for (final hook in group['hooks'] as List)
                if (_isOurs(hook)) hook as Map<Object?, Object?>,
    ];
  }

  bool _isOurs(Object? hook) =>
      hook is Map &&
      hook['command'] is String &&
      (hook['command'] as String).trimRight().endsWith(marker);

  Object? _withoutOurs(Object? group) {
    if (group is! Map || group['hooks'] is! List) return group;
    final hooks = (group['hooks'] as List).where((h) => !_isOurs(h)).toList();
    if (hooks.isEmpty) return null;
    return {...group, 'hooks': hooks};
  }
}
