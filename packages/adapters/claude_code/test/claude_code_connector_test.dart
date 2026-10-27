import 'package:test/test.dart';
import 'package:unswitch_claude_code/unswitch_claude_code.dart';

void main() {
  const connector = ClaudeCodeConnector();
  const binary = '/Users/me/.local/bin/unswitch';

  final userSettings = <String, Object?>{
    'model': 'opus',
    'hooks': {
      'Stop': [
        {
          'hooks': [
            {'type': 'command', 'command': 'say done'},
          ],
        },
      ],
    },
  };

  test('connect adds every hook, keeps the person\'s own', () {
    final result = connector.connected(userSettings, ingestCommand: binary);
    final hooks = result['hooks'] as Map<String, Object?>;

    expect(result['model'], 'opus');
    expect(
      hooks.keys,
      containsAll([
        'SessionStart',
        'UserPromptSubmit',
        'Notification',
        'Stop',
        'PostToolUse',
        'PostToolUseFailure',
        'SessionEnd',
      ]),
    );
    final stop = hooks['Stop'] as List;
    expect(stop, hasLength(2));
    expect((stop.first as Map)['hooks'], [
      {'type': 'command', 'command': 'say done'},
    ]);
    final ours = ((stop.last as Map)['hooks'] as List).single as Map;
    expect(ours['async'], isTrue);
    expect(
      ours['command'],
      "'/Users/me/.local/bin/unswitch' ingest claude-code Stop "
      '>/dev/null 2>&1 || true # unswitch',
    );
    final end =
        (((hooks['SessionEnd'] as List).single as Map)['hooks'] as List).single
            as Map;
    expect(end['timeout'], 2);
    expect(end.containsKey('async'), isFalse);
    final prompt =
        (((hooks['UserPromptSubmit'] as List).single as Map)['hooks'] as List)
                .single
            as Map;
    expect(prompt['timeout'], 5);
    expect(prompt.containsKey('async'), isFalse);
    expect(
      prompt['command'],
      "'/Users/me/.local/bin/unswitch' ingest claude-code UserPromptSubmit "
      '2>/dev/null || true # unswitch',
    );
    expect(connector.isConnected(result), isTrue);
    // The input is never modified.
    expect((userSettings['hooks'] as Map)['Stop'], hasLength(1));
  });

  test('connecting twice keeps one copy of each hook', () {
    final twice = connector.connected(
      connector.connected(userSettings, ingestCommand: binary),
      ingestCommand: '/elsewhere/unswitch',
    );
    final stop = (twice['hooks'] as Map)['Stop'] as List;
    expect(stop, hasLength(2));
    expect(stop.last.toString(), contains('/elsewhere/unswitch'));
  });

  test('disconnect restores the settings exactly', () {
    final restored = connector.disconnected(
      connector.connected(userSettings, ingestCommand: binary),
    );
    expect(restored, userSettings);
    expect(connector.isConnected(restored), isFalse);
  });

  test('disconnect removes the hooks key it created', () {
    final restored = connector.disconnected(
      connector.connected({'model': 'opus'}, ingestCommand: binary),
    );
    expect(restored, {'model': 'opus'});
  });

  test('a path with a quote stays one shell word', () {
    final result = connector.connected(
      {},
      ingestCommand: "/Users/o'neil/unswitch",
    );
    final command =
        ((((result['hooks'] as Map)['Stop'] as List).single as Map)['hooks']
                as List)
            .single['command'];
    expect(command, startsWith(r"'/Users/o'\''neil/unswitch' ingest"));
  });

  test(
    'configuration files: default, CLAUDE_CONFIG_DIR, extras, no duplicates',
    () {
      expect(
        connector.configurationFiles(
          {'HOME': '/Users/me', 'CLAUDE_CONFIG_DIR': '/profiles/a/home/'},
          extraFolders: ['/profiles/b/home', '/Users/me/.claude'],
        ),
        [
          '/Users/me/.claude/settings.json',
          '/profiles/a/home/settings.json',
          '/profiles/b/home/settings.json',
        ],
      );
    },
  );

  test('searches the known tools and the ~/.claude-* habit', () {
    final searches = connector.searchPatterns({'HOME': '/Users/me'});
    expect(searches.map((s) => s.pattern), [
      '/Users/me/Library/Application Support/orca/claude-profiles/*/home',
      '/Users/me/.claude-profiles/*',
      '/Users/me/.ccs/instances/*',
      '/Users/me/.claude-*',
    ]);
    expect(searches.last.markers, isNot(contains('projects')));
    expect(connector.searchPatterns({}), isEmpty);
    expect(connector.configurationFileIn('/a/home/'), '/a/home/settings.json');
  });

  test('reads back the executable its hooks call, quotes included', () {
    expect(connector.ingestCommandOf(userSettings), isNull);
    expect(
      connector.ingestCommandOf(
        connector.connected(userSettings, ingestCommand: binary),
      ),
      binary,
    );
    expect(
      connector.ingestCommandOf(
        connector.connected({}, ingestCommand: "/Users/o'neil/unswitch"),
      ),
      "/Users/o'neil/unswitch",
    );
  });
}
