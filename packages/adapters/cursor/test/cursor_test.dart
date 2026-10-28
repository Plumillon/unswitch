import 'dart:io';

import 'package:test/test.dart';
import 'package:unswitch_core/adapter.dart';
import 'package:unswitch_cursor/unswitch_cursor.dart';

String fixture(String name) =>
    File('test/fixtures/$name.json').readAsStringSync();

void main() {
  const adapter = CursorAdapter();
  const connector = CursorConnector();

  group('adapter', () {
    test('every event of a conversation shares one session', () {
      for (final (event, file, expected) in [
        ('sessionStart', 'session_start', EventType.sessionStart),
        ('beforeSubmitPrompt', 'before_submit_prompt', EventType.humanInput),
        ('stop', 'stop', EventType.agentDone),
      ]) {
        final signal = adapter.map(nativeEvent: event, payload: fixture(file))!;
        expect(signal.type, expected, reason: event);
        expect(signal.agent, 'cursor');
        expect(signal.nativeSessionId, 'conv_1');
        expect(signal.workingDirectory, '/Users/me/secret-project');
      }
    });

    test('session_id when there is no conversation_id', () {
      expect(
        adapter
            .map(nativeEvent: 'sessionEnd', payload: '{"session_id":"s"}')!
            .nativeSessionId,
        's',
      );
    });

    test('malformed payloads and unknown events are ignored', () {
      expect(adapter.map(nativeEvent: 'stop', payload: 'nope'), isNull);
      expect(adapter.map(nativeEvent: 'stop', payload: '{}'), isNull);
      expect(
        adapter.map(nativeEvent: 'afterFileEdit', payload: fixture('stop')),
        isNull,
      );
    });

    test('no chat warning, and no decisions recorded', () {
      expect(adapter.warningOutput('Slow down'), isNull);
      expect(
        adapter.capabilities.emits,
        isNot(contains(EventType.agentNeedsInput)),
      );
    });
  });

  group('connector', () {
    final existing = <String, Object?>{
      'version': 1,
      'hooks': {
        'afterFileEdit': [
          {'command': './hooks/format.sh'},
        ],
        'stop': [
          {'command': './hooks/notify.sh', 'timeout': 10},
        ],
      },
    };

    test('appends after existing hooks', () {
      final result = connector.connected(
        existing,
        ingestCommand: '/Apps/unswitch',
      );
      final hooks = result['hooks'] as Map;
      expect(result['version'], 1);
      expect(
        hooks['afterFileEdit'],
        (existing['hooks'] as Map)['afterFileEdit'],
      );
      final stop = hooks['stop'] as List;
      expect(stop.first, {'command': './hooks/notify.sh', 'timeout': 10});
      expect(stop.last, {
        'command': "'/Apps/unswitch' ingest cursor stop >/dev/null 2>&1 || true # unswitch",
        'timeout': 5,
      });
      expect(connector.isConnected(result), isTrue);
      expect(connector.ingestCommandOf(result), '/Apps/unswitch');
    });

    test('the prompt hook always lets the prompt through', () async {
      final result = connector.connected(
        {},
        ingestCommand: '/nonexistent/unswitch',
      );
      final prompt =
          ((result['hooks'] as Map)['beforeSubmitPrompt'] as List).single
              as Map;
      final run = await Process.run('/bin/sh', [
        '-c',
        prompt['command'] as String,
      ]);
      expect(run.exitCode, 0);
      expect((run.stdout as String).trim(), '{"continue":true}');
    });

    test('a new file gets a version; disconnect restores the file exactly', () {
      expect(connector.connected({}, ingestCommand: '/x')['version'], 1);
      expect(
        connector.disconnected(
          connector.connected(existing, ingestCommand: '/x/unswitch'),
        ),
        existing,
      );
    });

    test('where Cursor keeps its configuration', () {
      expect(connector.configurationFiles({'HOME': '/Users/me'}), [
        '/Users/me/.cursor/hooks.json',
      ]);
    });
  });
}
