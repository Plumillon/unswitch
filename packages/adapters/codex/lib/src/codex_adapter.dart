import 'dart:convert';

import 'package:unswitch_core/adapter.dart';

/// Maps Codex CLI hook payloads (https://learn.chatgpt.com/docs/hooks, read
/// 2026-10-28) to canonical events. Reads only `session_id`, `cwd` and
/// `agent_id`: never the prompt, the tool input or output, or the transcript.
class CodexAdapter implements AgentAdapter {
  static const String agent = 'codex';
  static const String version = '0.1.0';

  const CodexAdapter();

  @override
  AgentCapabilitiesEntity get capabilities => const AgentCapabilitiesEntity(
    agent: agent,
    adapterVersion: version,
    emits: {
      EventType.sessionStart,
      EventType.sessionEnd,
      EventType.humanInput,
      EventType.agentNeedsInput,
      EventType.agentDone,
      EventType.agentWorking,
    },
  );

  @override
  NativeSignalDto? map({
    required String nativeEvent,
    required String payload,
    Map<String, String> environment = const {},
  }) {
    final Object? json;
    try {
      json = jsonDecode(payload);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?>) return null;
    final sessionId = json['session_id'];
    if (sessionId is! String || sessionId.isEmpty) return null;

    // Subagents report under their parent's session id, with an agent_id:
    // their turns are not the person's.
    final isSubagent = json['agent_id'] != null;
    final eventName = nativeEvent.isNotEmpty
        ? nativeEvent
        : json['hook_event_name'];
    final type = switch (eventName) {
      'SessionStart' => EventType.sessionStart,
      'SessionEnd' => EventType.sessionEnd,
      'UserPromptSubmit' when !isSubagent => EventType.humanInput,
      // "runs when Codex is about to ask for approval".
      'PermissionRequest' => EventType.agentNeedsInput,
      'Stop' => EventType.agentDone,
      'PostToolUse' => EventType.agentWorking,
      _ => null,
    };
    if (type == null) return null;

    final cwd = json['cwd'];
    return NativeSignalDto(
      type: type,
      agent: agent,
      adapterVersion: version,
      nativeSessionId: sessionId,
      workingDirectory: cwd is String ? cwd : null,
    );
  }

  /// `systemMessage`: "Surfaced as a warning in the UI", on UserPromptSubmit.
  @override
  String? warningOutput(String message) =>
      jsonEncode({'systemMessage': message});

  /// Prompts counted from hooks: Codex marks subagent turns with `agent_id`, which [map] leaves out.
  @override
  String? transcriptOf({
    required String payload,
    Map<String, String> environment = const {},
  }) => null;

  @override
  NativeSignalDto? mapTranscriptLine(String line) => null;
}
