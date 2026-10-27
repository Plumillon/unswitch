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

  test('ignores prompts Claude Code started itself', () {
    expect(map('UserPromptSubmit', 'user_prompt_submit_auto_turn'), isNull);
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
