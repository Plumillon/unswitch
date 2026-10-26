import 'dart:convert';

import 'package:unswitch_core/adapter.dart';

/// Maps Claude Code hook payloads (https://code.claude.com/docs/en/hooks) to
/// canonical events. Reads only `session_id`, `cwd`, `source` and
/// `notification_type`: never the prompt, the message, the tool input or
/// output, or the transcript.
class ClaudeCodeAdapter implements AgentAdapter {
  static const String agent = 'claude-code';
  static const String version = '0.1.0';

  /// Notification types where Claude waits on a person's decision. `idle_prompt`
  /// is left out: it repeats a wait that `Stop` already recorded.
  static const Set<String> _needsInputNotifications = {
    'permission_prompt',
    'elicitation_dialog',
    'elicitation_url_dialog',
    'agent_needs_input',
  };

  const ClaudeCodeAdapter();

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
  NativeSignalDto? map({required String nativeEvent, required String payload}) {
    final Object? json;
    try {
      json = jsonDecode(payload);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?>) return null;

    final sessionId = json['session_id'];
    if (sessionId is! String || sessionId.isEmpty) return null;

    final eventName = nativeEvent.isNotEmpty
        ? nativeEvent
        : json['hook_event_name'];
    final type = switch (eventName) {
      'SessionStart' => EventType.sessionStart,
      'SessionEnd' => EventType.sessionEnd,
      'UserPromptSubmit' when _isTypedByPerson(json['source']) =>
        EventType.humanInput,
      'Notification'
          when _needsInputNotifications.contains(json['notification_type']) =>
        EventType.agentNeedsInput,
      'Stop' => EventType.agentDone,
      // A tool ran: if a decision was pending, the person answered it.
      'PostToolUse' || 'PostToolUseFailure' => EventType.agentWorking,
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

  /// Prompts also fire for turns Claude Code starts itself (`subagent_resume`,
  /// `background_resume`, `auto_turn`). Versions without `source` only fired
  /// for typed prompts.
  bool _isTypedByPerson(Object? source) => source == null || source == 'user';
}
