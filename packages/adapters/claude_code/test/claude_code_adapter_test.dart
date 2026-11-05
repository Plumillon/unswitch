import 'dart:io';

import 'package:unswitch_claude_code/unswitch_claude_code.dart';
import 'package:unswitch_core/adapter.dart';
import 'package:test/test.dart';

String fixture(String name) =>
    File('test/fixtures/$name.json').readAsStringSync();

void main() {
  const adapter = ClaudeCodeAdapter();

  NativeSignalDto? map(String nativeEvent, String fixtureName) =>
      adapter.map(nativeEvent: nativeEvent, payload: fixture(fixtureName));

  group('maps documented hook events', () {
    final cases = {
      ('SessionStart', 'session_start'): EventType.sessionStart,
      ('SessionEnd', 'session_end'): EventType.sessionEnd,
      ('UserPromptSubmit', 'user_prompt_submit'): EventType.humanInput,
      ('Notification', 'notification_permission'): EventType.agentNeedsInput,
      ('Stop', 'stop'): EventType.agentDone,
      ('PostToolUse', 'post_tool_use'): EventType.agentWorking,
      ('PostToolUseFailure', 'post_tool_use'): EventType.agentWorking,
    };
    cases.forEach((input, expected) {
      test('${input.$1} → $expected', () {
        final signal = map(input.$1, input.$2)!;
        expect(signal.type, expected);
        expect(signal.agent, 'claude-code');
        expect(signal.nativeSessionId, 'abc123');
        expect(signal.adapterVersion, ClaudeCodeAdapter.version);
      });
    });
  });

  test('a prompt submission is a moment for a warning, never counted', () {
    // The hook fires the same way for the person and for turns Claude Code
    // starts itself: neither is stored, the transcript says who sent it.
    for (final name in ['user_prompt_submit', 'user_prompt_submit_auto_turn']) {
      final signal = map('UserPromptSubmit', name)!;
      expect(signal.type, EventType.humanInput);
      expect(signal.recorded, isFalse);
    }
    expect(map('Stop', 'stop')!.recorded, isTrue);
  });

  group('the transcript says who sent each message', () {
    final lines = File('test/fixtures/transcript.jsonl').readAsLinesSync();
    List<NativeSignalDto?> mapped() => [
      for (final line in lines) adapter.mapTranscriptLine(line),
    ];

    test('only the person\'s messages: typed, queued or remote', () {
      final prompts = mapped().nonNulls.toList();
      expect(prompts.map((p) => p.timestamp!.toUtc().toIso8601String()), [
        '2026-11-05T08:50:42.677Z',
        '2026-11-05T08:48:44.868Z',
        '2026-10-01T10:00:00.000Z', // an older line, without origin
        '2026-11-05T09:13:16.544Z', // slipped into a running turn
      ]);
      for (final prompt in prompts) {
        expect(prompt.type, EventType.humanInput);
        expect(prompt.nativeSessionId, 'abc123');
        expect(prompt.recorded, isTrue);
      }
    });

    test('never automatic turns, results, meta lines or replies', () {
      // Task notification, another session, a tool result, /clear, a
      // summary, the assistant's reply, a broken line.
      expect(mapped().sublist(2, 8), everyElement(isNull));
      // A task notification slipped into a turn, another attachment, a
      // broken line.
      expect(mapped().sublist(mapped().length - 3), everyElement(isNull));
    });

    test('never carries the message', () {
      final prompt = adapter.mapTranscriptLine(lines.first)!;
      expect(prompt.workingDirectory, '/Users/me/secret-project');
      expect(
        [prompt.agent, prompt.nativeSessionId, prompt.adapterVersion].join(),
        isNot(contains('sk_live')),
      );
    });

    test('where the transcript is, never for another agent\'s hooks', () {
      final payload = fixture('user_prompt_submit');
      expect(
        adapter.transcriptOf(payload: payload),
        '/Users/me/.claude/projects/p/abc123.jsonl',
      );
      expect(
        adapter.transcriptOf(
          payload: payload,
          environment: const {'CURSOR_VERSION': '2.4'},
        ),
        isNull,
      );
      expect(adapter.transcriptOf(payload: 'nope'), isNull);
    });
  });

  test('ignores idle reminders', () {
    expect(map('Notification', 'notification_idle'), isNull);
  });

  test('ignores events with no canonical meaning', () {
    expect(map('PreToolUse', 'stop'), isNull);
  });

  test('falls back to hook_event_name when no native event is given', () {
    expect(map('', 'stop')!.type, EventType.agentDone);
  });

  test('returns null on malformed payloads', () {
    expect(adapter.map(nativeEvent: 'Stop', payload: 'not json'), isNull);
    expect(adapter.map(nativeEvent: 'Stop', payload: '[]'), isNull);
    expect(adapter.map(nativeEvent: 'Stop', payload: '{}'), isNull);
    expect(adapter.map(nativeEvent: 'Stop', payload: ''), isNull);
  });

  test('declares every canonical event it emits', () {
    expect(adapter.capabilities.emits, EventType.values.toSet());
  });

  group('hooks run by another agent are not Claude Code sessions', () {
    test('inside Cursor (environment)', () {
      expect(
        adapter.map(
          nativeEvent: 'Stop',
          payload: fixture('stop'),
          environment: {'CURSOR_VERSION': '2.4.0'},
        ),
        isNull,
      );
    });

    test('inside Cursor (payload)', () {
      expect(
        adapter.map(
          nativeEvent: 'Stop',
          payload: '{"session_id":"abc123","cursor_version":"2.4.0"}',
        ),
        isNull,
      );
    });

    test('inside Devin Local', () {
      expect(
        adapter.map(
          nativeEvent: 'Stop',
          payload: fixture('stop'),
          environment: {'DEVIN_PROJECT_DIR': '/work'},
        ),
        isNull,
      );
    });

    test('plain Claude Code environment still records', () {
      expect(
        adapter.map(
          nativeEvent: 'Stop',
          payload: fixture('stop'),
          environment: {'HOME': '/Users/me', 'CLAUDE_PROJECT_DIR': '/work'},
        ),
        isNotNull,
      );
    });
  });

  test('warnings are a systemMessage, shown to the person only', () {
    expect(
      adapter.warningOutput('Slower is fine'),
      '{"systemMessage":"Slower is fine"}',
    );
  });
}
