import 'dart:convert';

import 'package:unswitch_core/adapter.dart';

/// Maps Claude Code hook payloads (https://code.claude.com/docs/en/hooks) to
/// canonical events, reading only `session_id`, `cwd`, `notification_type`
/// and `transcript_path`: never the prompt, the tool input or output. The
/// person's prompts are counted from the transcript, which alone says who
/// sent each message ([mapTranscriptLine]); nothing of a message is kept.
class ClaudeCodeAdapter implements AgentAdapter {
  static const String agent = 'claude-code';

  /// 0.2.0: prompts counted from the transcript (2026-11-05).
  static const String version = '0.2.0';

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

  /// Agents that also run the hooks in Claude Code's settings, and the
  /// environment variable they set for their hooks: Cursor
  /// (https://cursor.com/docs/reference/third-party-hooks, on by default) and
  /// Devin Local (https://docs.devin.ai/cli/extensibility/hooks/overview).
  /// Their sessions belong to their own adapters, never to Claude Code.
  static const List<String> _otherAgentsEnvironment = [
    'CURSOR_VERSION',
    'DEVIN_PROJECT_DIR',
  ];

  @override
  NativeSignalDto? map({
    required String nativeEvent,
    required String payload,
    Map<String, String> environment = const {},
  }) {
    if (_otherAgentsEnvironment.any(environment.containsKey)) return null;
    final Object? json;
    try {
      json = jsonDecode(payload);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?>) return null;
    if (json.containsKey('cursor_version')) return null;

    final sessionId = json['session_id'];
    if (sessionId is! String || sessionId.isEmpty) return null;

    final eventName = nativeEvent.isNotEmpty
        ? nativeEvent
        : json['hook_event_name'];
    final type = switch (eventName) {
      'SessionStart' => EventType.sessionStart,
      'SessionEnd' => EventType.sessionEnd,
      // Fires for the person's prompts and for turns Claude Code starts on
      // its own, with nothing to tell them apart, and not for messages queued
      // during a turn: the moment a warning may show, never counted. The
      // prompts are counted from the transcript.
      'UserPromptSubmit' => EventType.humanInput,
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
      recorded: type != EventType.humanInput,
    );
  }

  @override
  String? transcriptOf({
    required String payload,
    Map<String, String> environment = const {},
  }) {
    if (_otherAgentsEnvironment.any(environment.containsKey)) return null;
    final json = _decode(payload);
    if (json == null || json.containsKey('cursor_version')) return null;
    final path = json['transcript_path'];
    return path is String && path.isNotEmpty ? path : null;
  }

  /// Claude Code labels each message in its transcript with who sent it
  /// (`origin.kind`: `human`, or `task-notification`, `peer`… for turns it
  /// starts itself; checked 2026-11-05, Claude Code 2.1). Typed, queued and
  /// Remote Control messages are all `human`. A message slipped into a
  /// running turn is a `queued_command` attachment, labelled the same way.
  /// Older lines without `origin` fall back to `promptSource`. Undocumented
  /// format: a line it cannot read is not counted. Decodes the line (it holds
  /// the message) but keeps only who, when, and which session.
  @override
  NativeSignalDto? mapTranscriptLine(String line) {
    final json = _decode(line);
    if (json == null) return null;
    if (json['type'] == 'attachment') return _queuedDuringTurn(json);
    if (json['type'] != 'user') return null;
    if (json['isMeta'] == true ||
        json['isSidechain'] == true ||
        json['isCompactSummary'] == true) {
      return null;
    }
    final origin = json['origin'];
    final byPerson = origin is Map
        ? origin['kind'] == 'human'
        : _personSources.contains(json['promptSource']);
    if (!byPerson) return null;

    return _prompt(json['sessionId'], json['timestamp'], json['cwd']);
  }

  NativeSignalDto? _queuedDuringTurn(Map<String, Object?> json) {
    final attachment = json['attachment'];
    if (json['isSidechain'] == true ||
        attachment is! Map ||
        attachment['type'] != 'queued_command') {
      return null;
    }
    final origin = attachment['origin'];
    if (origin is! Map || origin['kind'] != 'human') return null;
    return _prompt(
      json['sessionId'],
      attachment['timestamp'] ?? json['timestamp'],
      json['cwd'],
    );
  }

  NativeSignalDto? _prompt(Object? sessionId, Object? time, Object? cwd) {
    final timestamp = DateTime.tryParse('$time');
    if (sessionId is! String || sessionId.isEmpty || timestamp == null) {
      return null;
    }
    return NativeSignalDto(
      type: EventType.humanInput,
      agent: agent,
      adapterVersion: version,
      nativeSessionId: sessionId,
      workingDirectory: cwd is String ? cwd : null,
      timestamp: timestamp,
    );
  }

  static const Set<String> _personSources = {
    'typed',
    'queued',
    'suggestion_accepted',
  };

  Map<String, Object?>? _decode(String text) {
    try {
      final json = jsonDecode(text);
      return json is Map<String, Object?> ? json : null;
    } on FormatException {
      return null;
    }
  }

  /// `systemMessage`: "Warning message shown to the user", not to the model
  /// (https://code.claude.com/docs/en/hooks). Printed by the prompt hook,
  /// which Claude Code waits for.
  @override
  String? warningOutput(String message) =>
      jsonEncode({'systemMessage': message});
}
