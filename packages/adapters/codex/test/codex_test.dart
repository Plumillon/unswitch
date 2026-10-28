import 'dart:io';

import 'package:test/test.dart';
import 'package:unswitch_codex/unswitch_codex.dart';
import 'package:unswitch_core/adapter.dart';

String fixture(String name) =>
    File('test/fixtures/$name.json').readAsStringSync();

void main() {
  const adapter = CodexAdapter();
  const connector = CodexConnector();

  group('adapter', () {
    test('maps the documented events', () {
      for (final (event, file, expected) in [
        ('UserPromptSubmit', 'user_prompt_submit', EventType.humanInput),
        ('PermissionRequest', 'permission_request', EventType.agentNeedsInput),
        ('Stop', 'stop', EventType.agentDone),
        ('SessionEnd', 'session_end', EventType.sessionEnd),
      ]) {
        final signal = adapter.map(nativeEvent: event, payload: fixture(file))!;
        expect(signal.type, expected, reason: event);
        expect(signal.agent, 'codex');
        expect(signal.nativeSessionId, 'thr_123');
      }
    });

    test('a subagent turn is not the person typing', () {
      expect(
        adapter.map(
          nativeEvent: 'UserPromptSubmit',
          payload: fixture('user_prompt_submit_subagent'),
        ),
        isNull,
      );
    });

    test('never carries the prompt or tool input', () {
      final signal = adapter.map(
        nativeEvent: 'UserPromptSubmit',
        payload: fixture('user_prompt_submit'),
      )!;
      expect(signal.workingDirectory, '/Users/me/secret-project');
      expect(
        '${signal.type}${signal.nativeSessionId}',
        isNot(contains('sk_live')),
      );
    });

    test('malformed payloads are ignored', () {
      expect(adapter.map(nativeEvent: 'Stop', payload: 'nope'), isNull);
      expect(adapter.map(nativeEvent: 'Stop', payload: '{}'), isNull);
    });

    test('warnings are a systemMessage', () {
      expect(
        adapter.warningOutput('Slow down'),
        '{"systemMessage":"Slow down"}',
      );
    });
  });

  group('connector', () {
    final orca = <String, Object?>{
      'hooks': {
        'UserPromptSubmit': [
          {
            'hooks': [
              {
                'type': 'command',
                'command': ': orca-agent-hook-form=1; true',
                'timeout': 10,
              },
            ],
          },
        ],
      },
    };

    test('appends after existing hooks, so their trust stays valid', () {
      final result = connector.connected(orca, ingestCommand: '/Apps/unswitch');
      final prompt = (result['hooks'] as Map)['UserPromptSubmit'] as List;
      expect(prompt.first, (orca['hooks'] as Map)['UserPromptSubmit'][0]);
      final ours = ((prompt.last as Map)['hooks'] as List).single as Map;
      expect(ours['timeout'], 5);
      expect(ours.containsKey('async'), isFalse);
      expect(
        ours['command'],
        "'/Apps/unswitch' ingest codex UserPromptSubmit 2>/dev/null || true # unswitch",
      );
      final end =
          (((result['hooks'] as Map)['SessionEnd'] as List).single
                  as Map)['hooks']
              as List;
      expect((end.single as Map)['timeout'], 3);
      final stop =
          (((result['hooks'] as Map)['Stop'] as List).single as Map)['hooks']
              as List;
      expect((stop.single as Map)['async'], isTrue);
      expect(connector.isConnected(result), isTrue);
      expect(connector.ingestCommandOf(result), '/Apps/unswitch');
    });

    test('disconnect restores the file exactly', () {
      expect(
        connector.disconnected(
          connector.connected(orca, ingestCommand: '/x/unswitch'),
        ),
        orca,
      );
    });

    test('where Codex keeps its configuration', () {
      expect(
        connector.configurationFiles({
          'HOME': '/Users/me',
          'CODEX_HOME': '/custom/codex',
        }),
        ['/Users/me/.codex/hooks.json', '/custom/codex/hooks.json'],
      );
      expect(
        connector.searchPatterns({'HOME': '/Users/me'}).single.pattern,
        '/Users/me/Library/Application Support/orca/codex-accounts/*/home',
      );
    });
  });
}
