import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:unswitch_core/data.dart';
import 'package:unswitch_core/unswitch_core.dart';

import 'support/fakes.dart';

/// A fake agent whose configuration gets `{"unswitch": <command>}`.
class _FakeConnector implements AgentConnector {
  @override
  String get agent => 'agent-a';

  @override
  List<String> configurationFiles(
    Map<String, String> environment, {
    List<String> extraFolders = const [],
  }) => [
    '${environment['HOME']}/.agent-a/config.json',
    for (final folder in extraFolders) '$folder/config.json',
  ];

  @override
  bool isConnected(Map<String, Object?> configuration) =>
      configuration.containsKey('unswitch');

  @override
  Map<String, Object?> connected(
    Map<String, Object?> configuration, {
    required String ingestCommand,
  }) => {...configuration, 'unswitch': ingestCommand};

  @override
  Map<String, Object?> disconnected(Map<String, Object?> configuration) =>
      {...configuration}..remove('unswitch');
}

void main() {
  late Directory home;
  late AgentConnectionRepositoryImpl repository;

  setUp(() {
    home = tempDataFolder();
    repository = AgentConnectionRepositoryImpl(
      ConfigFileDataSource(),
      [_FakeConnector()],
      {'HOME': home.path},
    );
  });
  tearDown(() => home.deleteSync(recursive: true));

  File config() => File('${home.path}/.agent-a/config.json');

  test('skips an agent that is not set up on this machine', () async {
    final result = await ConnectAgentsUseCase(
      SilentLogger(),
      repository,
    ).call(param: const ConnectAgentsInput(ingestCommand: '/bin/unswitch'));
    expect(result, isEmpty);
    expect(Directory('${home.path}/.agent-a').existsSync(), isFalse);
  });

  test('connects, keeps the rest, backs up once, disconnects', () async {
    config()
      ..createSync(recursive: true)
      ..writeAsStringSync('{"theme": "dark"}');

    final connected = await ConnectAgentsUseCase(
      SilentLogger(),
      repository,
    ).call(param: const ConnectAgentsInput(ingestCommand: '/bin/unswitch'));
    expect(connected.single.connected, isTrue);
    expect(jsonDecode(config().readAsStringSync()), {
      'theme': 'dark',
      'unswitch': '/bin/unswitch',
    });
    expect(
      File('${config().path}.unswitch-backup').readAsStringSync(),
      '{"theme": "dark"}',
    );

    final disconnected = await DisconnectAgentsUseCase(
      SilentLogger(),
      repository,
    ).call(param: const []);
    expect(disconnected.single.connected, isFalse);
    expect(jsonDecode(config().readAsStringSync()), {'theme': 'dark'});
  });

  test('an unreadable configuration is left untouched', () async {
    config()
      ..createSync(recursive: true)
      ..writeAsStringSync('{ not json');

    final result = await ConnectAgentsUseCase(
      SilentLogger(),
      repository,
    ).call(param: const ConnectAgentsInput(ingestCommand: '/bin/unswitch'));
    expect(result.single.connected, isFalse);
    expect(config().readAsStringSync(), '{ not json');
  });
}
