@Timeout(Duration(minutes: 2))
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// End-to-end checks on the compiled `unswitch`, the way hooks run it.
void main() {
  late Directory work;
  late String unswitch;

  final fixtures = '../packages/adapters/claude_code/test/fixtures';

  setUpAll(() async {
    work = Directory.systemTemp.createTempSync('al_exe_test_');
    unswitch = '${work.path}/unswitch';
    final build = await Process.run('dart', [
      'compile',
      'exe',
      'bin/unswitch.dart',
      '-o',
      unswitch,
    ]);
    expect(build.exitCode, 0, reason: '${build.stdout}${build.stderr}');
  });

  tearDownAll(() => work.deleteSync(recursive: true));

  Future<ProcessResult> run(
    List<String> arguments, {
    String? stdinFile,
    required Map<String, String> environment,
  }) async {
    final process = await Process.start(
      unswitch,
      arguments,
      environment: environment,
      includeParentEnvironment: false,
    );
    if (stdinFile != null) {
      process.stdin.add(File(stdinFile).readAsBytesSync());
    }
    await process.stdin.close();
    final out = await process.stdout.transform(utf8.decoder).join();
    final err = await process.stderr.transform(utf8.decoder).join();
    return ProcessResult(process.pid, await process.exitCode, out, err);
  }

  test('ingest appends a canonical record and prints nothing', () async {
    final home = Directory('${work.path}/home1');
    final result = await run(
      ['ingest', 'claude-code', 'Stop'],
      stdinFile: '$fixtures/user_prompt_submit.json',
      environment: {'UNSWITCH_HOME': home.path},
    );

    expect(result.exitCode, 0);
    expect(result.stdout, isEmpty);
    expect(result.stderr, isEmpty);
    final record = File('${home.path}/events.jsonl').readAsStringSync();
    expect(record, contains('"event":"agent.done"'));
    expect(record, contains('"session_key":"claude-code:abc123"'));
    for (final secret in [
      'Refactor',
      'stripe',
      'sk_live',
      '/Users',
      'secret-project',
    ]) {
      expect(record, isNot(contains(secret)));
    }
  });

  test('ingest exits 0 silently when the data folder is unwritable', () async {
    final locked = Directory('${work.path}/locked')..createSync();
    await Process.run('chmod', ['500', locked.path]);
    addTearDown(() => Process.runSync('chmod', ['700', locked.path]));

    final result = await run(
      ['ingest', 'claude-code', 'Stop'],
      stdinFile: '$fixtures/stop.json',
      environment: {'UNSWITCH_HOME': '${locked.path}/data'},
    );
    expect(result.exitCode, 0);
    expect(result.stdout, isEmpty);
    expect(result.stderr, isEmpty);
  });

  test(
    'ingest exits 0 silently without HOME, unknown agent or bad payload',
    () async {
      for (final (arguments, environment) in [
        (['ingest', 'claude-code', 'Stop'], <String, String>{}),
        (
          ['ingest', 'unknown-agent', 'Stop'],
          {'UNSWITCH_HOME': '${work.path}/h2'},
        ),
        (['ingest'], {'UNSWITCH_HOME': '${work.path}/h2'}),
      ]) {
        final result = await run(
          arguments,
          stdinFile: '$fixtures/stop.json',
          environment: environment,
        );
        expect(result.exitCode, 0, reason: '$arguments');
        expect(result.stdout, isEmpty);
        expect(result.stderr, isEmpty);
      }
    },
  );

  test('fatigue then report shows the score', () async {
    final environment = {'UNSWITCH_HOME': '${work.path}/h3'};
    expect((await run(['fatigue', '3'], environment: environment)).exitCode, 0);
    expect(
      (await run(['fatigue', '9'], environment: environment)).exitCode,
      64,
    );

    final report = await run([
      'report',
      '--days',
      '1',
    ], environment: environment);
    expect(report.exitCode, 0);
    expect(report.stdout, contains('Fatigue'));
    expect((report.stdout as String).trim().split('\n').last, endsWith('3'));
  });

  test('fatigue for a forgotten day; never a day to come', () async {
    final environment = {'UNSWITCH_HOME': '${work.path}/h5'};
    final today = DateTime.now();
    String date(DateTime d) =>
        '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
    final yesterday = date(DateTime(today.year, today.month, today.day - 1));
    final tomorrow = date(DateTime(today.year, today.month, today.day + 1));

    final past = await run([
      'fatigue',
      '2',
      '--day',
      yesterday,
    ], environment: environment);
    expect(past.exitCode, 0);
    expect(past.stdout, contains('recorded for $yesterday'));
    expect(
      (await run([
        'fatigue',
        '2',
        '--day',
        tomorrow,
      ], environment: environment)).exitCode,
      64,
    );
    expect(
      (await run([
        'fatigue',
        '2',
        '--day',
        'yesterday',
      ], environment: environment)).exitCode,
      64,
    );

    final report = await run([
      'report',
      '--days',
      '2',
    ], environment: environment);
    final row = (report.stdout as String)
        .split('\n')
        .firstWhere((l) => l.startsWith(yesterday));
    expect(row.trim(), endsWith('2'));
  });

  test(
    'a permission answer is recorded once, not once per tool call',
    () async {
      final home = Directory('${work.path}/h4');
      final environment = {'UNSWITCH_HOME': home.path};
      Future<void> hook(String event, String fixture) async {
        final result = await run(
          ['ingest', 'claude-code', event],
          stdinFile: '$fixtures/$fixture.json',
          environment: environment,
        );
        expect(result.exitCode, 0);
        expect(result.stdout, isEmpty);
      }

      await hook('PostToolUse', 'post_tool_use');
      await hook('Notification', 'notification_permission');
      for (var i = 0; i < 3; i++) {
        await hook('PostToolUse', 'post_tool_use');
      }

      final events = File('${home.path}/events.jsonl').readAsLinesSync();
      expect(
        events.map((l) => RegExp(r'"event":"([^"]+)"').firstMatch(l)![1]),
        ['agent.needs_input', 'agent.working'],
      );
      expect(events.join(), isNot(contains('rm -rf')));
    },
  );

  test(
    'connect writes working hooks; disconnect restores the settings',
    () async {
      final home = Directory('${work.path}/home5')..createSync();
      final settings = File('${home.path}/.claude/settings.json')
        ..createSync(recursive: true)
        ..writeAsStringSync('{"model": "opus"}');
      final environment = {
        'HOME': home.path,
        'UNSWITCH_HOME': '${home.path}/.unswitch',
      };

      final connect = await run(['connect'], environment: environment);
      expect(connect.exitCode, 0, reason: '${connect.stderr}');
      expect(
        connect.stdout,
        contains('claude-code  connected  ~/.claude/settings.json'),
      );

      // Run the Stop hook exactly as Claude Code would: shell form, payload on stdin.
      final json =
          jsonDecode(settings.readAsStringSync()) as Map<String, Object?>;
      expect(json['model'], 'opus');
      final stop =
          ((((json['hooks'] as Map)['Stop'] as List).single as Map)['hooks']
                      as List)
                  .single
              as Map;
      final hook = await Process.start('sh', [
        '-c',
        stop['command'] as String,
      ], environment: environment);
      hook.stdin.add(File('$fixtures/stop.json').readAsBytesSync());
      await hook.stdin.close();
      expect(await hook.exitCode, 0);
      expect(await hook.stdout.transform(utf8.decoder).join(), isEmpty);
      expect(
        File('${home.path}/.unswitch/events.jsonl').readAsStringSync(),
        contains('"event":"agent.done"'),
      );

      final status = await run(['status'], environment: environment);
      expect(status.stdout, contains('connected'));

      final disconnect = await run(['disconnect'], environment: environment);
      expect(disconnect.exitCode, 0);
      expect(jsonDecode(settings.readAsStringSync()), {'model': 'opus'});
    },
  );

  test('connect never creates a configuration folder', () async {
    final home = Directory('${work.path}/home6')..createSync();
    final result = await run(['connect'], environment: {'HOME': home.path});
    expect(result.stdout, contains('No agent configuration found'));
    expect(Directory('${home.path}/.claude').existsSync(), isFalse);
  });

  group('chat warning when overloaded', () {
    String eventLine(DateTime at, String session) =>
        '{"ts":"${at.toUtc().toIso8601String()}","event":"human.input",'
        '"agent":"claude-code","session_key":"claude-code:$session",'
        '"project":"p","adapter_version":"0.1.0","schema_version":1}';

    Future<ProcessResult> prompt(Map<String, String> environment) => run(
      ['ingest', 'claude-code', 'UserPromptSubmit'],
      stdinFile: '$fixtures/user_prompt_submit.json',
      environment: environment,
    );

    test('a switch every minute for 20 minutes: warned once', () async {
      final home = Directory('${work.path}/h7')..createSync();
      final now = DateTime.now();
      File('${home.path}/events.jsonl').writeAsStringSync(
        [
          for (var m = 21, i = 0; m >= 1; m -= 1, i++)
            eventLine(now.subtract(Duration(minutes: m)), 's${i % 2}'),
          '',
        ].join('\n'),
      );
      final environment = {'UNSWITCH_HOME': home.path};

      final first = await prompt(environment);
      expect(first.exitCode, 0);
      final warning =
          jsonDecode(first.stdout as String) as Map<String, Object?>;
      expect(warning.keys, ['systemMessage']);
      expect(warning['systemMessage'], startsWith('Unswitch: '));
      expect(warning['systemMessage'], contains('Pick one session'));
      expect(first.stdout, isNot(contains('Refactor')));

      final second = await prompt(environment);
      expect(second.stdout, isEmpty, reason: 'within the 60-minute cooldown');
    });

    test('calm: nothing printed', () async {
      final home = Directory('${work.path}/h8')..createSync();
      final result = await prompt({'UNSWITCH_HOME': home.path});
      expect(result.exitCode, 0);
      expect(result.stdout, isEmpty);
    });

    test('warnings turned off in settings: nothing printed', () async {
      final home = Directory('${work.path}/h9')..createSync();
      final now = DateTime.now();
      File('${home.path}/events.jsonl').writeAsStringSync(
        [
          for (var m = 21, i = 0; m >= 1; m -= 1, i++)
            eventLine(now.subtract(Duration(minutes: m)), 's${i % 2}'),
          '',
        ].join('\n'),
      );
      File('${home.path}/settings.json')
          .writeAsStringSync('{"warnings_enabled": false}');
      final result = await prompt({'UNSWITCH_HOME': home.path});
      expect(result.stdout, isEmpty);
    });

    test('unswitch load shows the level', () async {
      final home = Directory('${work.path}/h10')..createSync();
      final now = DateTime.now();
      File('${home.path}/events.jsonl').writeAsStringSync(
        [
          for (var m = 21, i = 0; m >= 1; m -= 1, i++)
            eventLine(now.subtract(Duration(minutes: m)), 's${i % 2}'),
          '',
        ].join('\n'),
      );
      final result = await run(
        ['load'],
        environment: {'UNSWITCH_HOME': home.path},
      );
      expect(result.stdout, startsWith('Overloaded'));
    });
  });

  test('connect finds Orca profiles by itself, skips folders that are not Claude Code', () async {
    final home = Directory('${work.path}/home11')..createSync();
    final orca =
        '${home.path}/Library/Application Support/orca/claude-profiles';
    Directory('$orca/p1/home/projects').createSync(recursive: true);
    Directory('$orca/empty/home').createSync(recursive: true);

    final result = await run(['connect'], environment: {'HOME': home.path});
    expect(result.exitCode, 0);
    expect(
      result.stdout,
      contains(
        'claude-code  connected  ~/Library/Application Support/orca/claude-profiles/p1/home/settings.json',
      ),
    );
    expect(result.stdout, isNot(contains('empty')));
    expect(Directory('$orca/empty/home').listSync(), isEmpty);
  });

  test('test-warning: once per session, and status says where', () async {
    final environment = {
      'UNSWITCH_HOME': '${work.path}/h12',
      'HOME': '${work.path}/h12',
    };
    expect((await run(['test-warning'], environment: environment)).exitCode, 0);
    Future<ProcessResult> prompt() => run(
      ['ingest', 'claude-code', 'UserPromptSubmit'],
      stdinFile: '$fixtures/user_prompt_submit.json',
      environment: environment,
    );
    final first = await prompt();
    expect(
      (jsonDecode(first.stdout as String) as Map)['systemMessage'],
      startsWith('Unswitch: test warning.'),
    );
    expect((await prompt()).stdout, isEmpty, reason: 'same session: once');
    final status = await run(['status'], environment: environment);
    expect(status.stdout, contains('shown in 1 session(s): abc123'));
    final log = File('${work.path}/h12/warnings.jsonl').readAsLinesSync();
    expect(log.single, contains('"kind":"test"'));
    expect(log.single, contains('"session_key":"claude-code:abc123"'));
  });

  group('Claude Code prompts come from the transcript', () {
    late Directory home;
    late File transcript;
    late File payload;
    setUp(() {
      home = Directory(
        '${work.path}/t-${DateTime.now().microsecondsSinceEpoch}',
      )..createSync(recursive: true);
      transcript = File('${home.path}/session.jsonl')..writeAsStringSync('');
      payload = File('${home.path}/payload.json')
        ..writeAsStringSync(
          jsonEncode({
            'session_id': 'abc123',
            'cwd': '/w',
            'transcript_path': transcript.path,
          }),
        );
    });

    Future<ProcessResult> hook(String event) => run(
      ['ingest', 'claude-code', event],
      stdinFile: payload.path,
      environment: {'UNSWITCH_HOME': '${home.path}/data'},
    );

    String line(String kind, String time) =>
        '${jsonEncode({
          'type': 'user',
          'origin': {'kind': kind},
          'sessionId': 'abc123',
          'timestamp': time,
          'message': {'role': 'user', 'content': 'secret text'},
        })}\n';

    List<String> prompts() {
      final file = File('${home.path}/data/events.jsonl');
      if (!file.existsSync()) return const [];
      return file
          .readAsLinesSync()
          .where((l) => l.contains('human.input'))
          .toList();
    }

    test('only the person\'s messages, at their own time', () async {
      await hook('SessionStart');
      transcript.writeAsStringSync(
        line('human', '2026-11-05T08:50:42.677Z') +
            line('task-notification', '2026-11-05T08:51:00.000Z') +
            line('peer', '2026-11-05T08:52:00.000Z') +
            line('human', '2026-11-05T08:53:10.000Z'),
        mode: FileMode.append,
      );
      // The prompt hook itself stores nothing.
      await hook('UserPromptSubmit');
      await hook('Stop');
      expect(prompts(), hasLength(2));
      expect(prompts().first, contains('"ts":"2026-11-05T08:50:42.677Z"'));
      expect(prompts().last, contains('"ts":"2026-11-05T08:53:10.000Z"'));
      expect(
        File('${home.path}/data/events.jsonl').readAsStringSync(),
        isNot(contains('secret')),
      );
    });

    test('hooks running at once never count a line twice', () async {
      await hook('SessionStart');
      transcript.writeAsStringSync(
        [
          for (var i = 0; i < 40; i++)
            line('human', '2026-11-05T09:00:${'$i'.padLeft(2, '0')}.000Z'),
        ].join(),
        mode: FileMode.append,
      );
      await Future.wait([for (var i = 0; i < 6; i++) hook('PostToolUse')]);
      expect(prompts(), hasLength(40));
    });
  });

  test('diagnose: hooks and transcript structure, never any text', () async {
    final home = Directory('${work.path}/diag')..createSync(recursive: true);
    final env = {'UNSWITCH_HOME': '${home.path}/data'};
    final jsonl = File('${home.path}/rollout.jsonl');
    final text = File('${home.path}/chat.txt');
    expect((await run(['diagnose', 'start'], environment: env)).exitCode, 0);
    final now = DateTime.now().toUtc().add(const Duration(seconds: 1));
    String reply(int second) =>
        '${jsonEncode({
          'timestamp': now.add(Duration(seconds: second)).toIso8601String(),
          'type': 'response_item',
          'payload': {'type': 'message', 'role': 'assistant', 'content': 'SECRET'},
        })}\n';
    jsonl.writeAsStringSync(
      '${jsonEncode({
        'timestamp': now.toIso8601String(),
        'type': 'event_msg',
        'payload': {'type': 'user_message', 'kind': 'plain', 'message': 'SECRET one'},
      })}\n'
      '${reply(1)}${reply(2)}${reply(3)}'
      '${jsonEncode({'type': 'session_meta_like', 'id': 'x'})}\n'
      '${jsonEncode({'type': 'session_meta_like', 'id': 'y'})}\n',
    );
    text.writeAsStringSync('user: SECRET two\nassistant: SECRET three\n');
    for (final (agent, path) in [
      ('codex', jsonl.path),
      ('cursor', text.path),
    ]) {
      final payload = File('${home.path}/$agent.json')
        ..writeAsStringSync(
          jsonEncode({
            'session_id': 'abc123',
            'turn_id': 'turn_1',
            'hook_event_name': 'UserPromptSubmit',
            'transcript_path': path,
            'prompt': 'SECRET four',
            'loop_count': 1,
          }),
        );
      await run(
        ['ingest', agent, 'UserPromptSubmit'],
        stdinFile: payload.path,
        environment: env,
      );
    }
    final report =
        (await run(['diagnose', 'report'], environment: env)).stdout as String;
    expect(report, contains('HOOK codex UserPromptSubmit'));
    expect(report, contains('"turn_id":"turn_1"'));
    expect(report, contains('"loop_count":1'));
    expect(report, contains('payload.type=user_message'));
    expect(report, contains('payload.kind=plain'));
    expect(report, contains('text tag=user'));
    // Identical lines in a row are one entry; untimed lines are counted.
    expect(report, contains('payload.role=assistant'));
    expect(report, contains('×3'));
    expect(report, contains('2 × codex abc123: type=session_meta_like'));
    expect(report, contains('text tag=assistant'));
    expect(report, isNot(contains('SECRET')));

    expect((await run(['diagnose', 'stop'], environment: env)).exitCode, 0);
    expect(Directory('${home.path}/data/diagnose').existsSync(), isFalse);
  });
}
