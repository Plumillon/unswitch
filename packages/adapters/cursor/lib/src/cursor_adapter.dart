import 'dart:convert';

import 'package:unswitch_core/adapter.dart';

/// Maps Cursor hook payloads (https://cursor.com/docs/hooks, read 2026-10-28)
/// to canonical events. Reads only `conversation_id`, `session_id` and
/// `workspace_roots`: never the prompt, the attachments, the tool input or
/// output, or the transcript.
///
/// Cursor has no hook for a decision it waits on, so `agent.needs_input` is
/// a capability gap, and no way to show a message in the chat other than
/// blocking the prompt: warnings reach Cursor users as a notification.
class CursorAdapter implements AgentAdapter {
  static const String agent = 'cursor';
  static const String version = '0.1.0';

  const CursorAdapter();

  @override
  AgentCapabilitiesEntity get capabilities => const AgentCapabilitiesEntity(
    agent: agent,
    adapterVersion: version,
    emits: {
      EventType.sessionStart,
      EventType.sessionEnd,
      EventType.humanInput,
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

    // `conversation_id` is common to every hook; `session_id` only comes
    // with sessionStart and sessionEnd.
    final conversationId = json['conversation_id'];
    final sessionId = conversationId is String && conversationId.isNotEmpty
        ? conversationId
        : json['session_id'];
    if (sessionId is! String || sessionId.isEmpty) return null;

    final eventName = nativeEvent.isNotEmpty
        ? nativeEvent
        : json['hook_event_name'];
    final type = switch (eventName) {
      'sessionStart' => EventType.sessionStart,
      'sessionEnd' => EventType.sessionEnd,
      'beforeSubmitPrompt' => EventType.humanInput,
      'stop' => EventType.agentDone,
      'postToolUse' || 'postToolUseFailure' => EventType.agentWorking,
      _ => null,
    };
    if (type == null) return null;

    final roots = json['workspace_roots'];
    final root = roots is List && roots.isNotEmpty ? roots.first : null;
    return NativeSignalDto(
      type: type,
      agent: agent,
      adapterVersion: version,
      nativeSessionId: sessionId,
      workingDirectory: root is String ? root : null,
    );
  }

  /// `user_message` on beforeSubmitPrompt only shows when the prompt is
  /// blocked: Unswitch never blocks a prompt.
  @override
  String? warningOutput(String message) => null;

  /// Prompts counted from hooks: `beforeSubmitPrompt` is documented as the person submitting a prompt.
  @override
  String? transcriptOf({
    required String payload,
    Map<String, String> environment = const {},
  }) => null;

  @override
  NativeSignalDto? mapTranscriptLine(String line) => null;
}
