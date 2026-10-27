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
  List<String> searchPatterns(Map<String, String> environment) => [
    '${environment['HOME']}/launcher/profiles/*/home',
  ];

  @override
  List<String> get folderMarkers => const ['config.json', 'projects'];

  @override
  String configurationFileIn(String folder) => '$folder/config.json';

  @override
  String? ingestCommandOf(Map<String, Object?> configuration) =>
      configuration['unswitch'] as String?;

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
      FileDataSource(Directory('${home.path}/.unswitch')),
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

  test(
    'finds launcher profiles that look like a configuration, only those',
    () async {
      Directory('${home.path}/launcher/profiles/p1/home/projects')
          .createSync(recursive: true);
      File('${home.path}/launcher/profiles/p2/home/config.json')
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');
      Directory('${home.path}/launcher/profiles/p3/home')
          .createSync(recursive: true);

      final found = repository.readAll().map((c) => c.location).toList();
      expect(found, [
        '${home.path}/launcher/profiles/p1/home/config.json',
        '${home.path}/launcher/profiles/p2/home/config.json',
      ]);
    },
  );

  test(
    'connecting again changes nothing on disk when nothing changed',
    () async {
      config()
        ..createSync(recursive: true)
        ..writeAsStringSync('{"theme": "dark"}');
      final useCase = ConnectAgentsUseCase(SilentLogger(), repository);
      await useCase.call(
        param: const ConnectAgentsInput(ingestCommand: '/bin/unswitch'),
      );
      final firstWrite = config().lastModifiedSync();
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      await useCase.call(
        param: const ConnectAgentsInput(ingestCommand: '/bin/unswitch'),
      );
      expect(config().lastModifiedSync(), firstWrite);
    },
  );

  test(
    'keeping a setup current never connects a machine that never opted in',
    () async {
      config()
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');
      final useCase = ConnectAgentsUseCase(SilentLogger(), repository);
      const keepCurrent = ConnectAgentsInput(
        ingestCommand: '/bin/unswitch',
        onlyWhenAlreadyConnected: true,
      );

      expect(
        (await useCase.call(param: keepCurrent)).single.connected,
        isFalse,
      );

      // Once opted in, a new profile is connected by the same call.
      await useCase.call(
        param: const ConnectAgentsInput(ingestCommand: '/bin/unswitch'),
      );
      Directory('${home.path}/launcher/profiles/new/home/projects')
          .createSync(recursive: true);
      final result = await useCase.call(param: keepCurrent);
      expect(result, hasLength(2));
      expect(result.every((c) => c.connected), isTrue);
    },
  );

  test(
    'a folder named once is remembered, kept current, and can be forgotten',
    () async {
      final custom = Directory('${home.path}/elsewhere/profile')
        ..createSync(recursive: true);
      final useCase = ConnectAgentsUseCase(SilentLogger(), repository);
      await useCase.call(
        param: ConnectAgentsInput(
          ingestCommand: '/bin/unswitch',
          extraLocations: [custom.path],
        ),
      );
      // Found again without being named.
      expect(
        repository.readAll().map((c) => (c.location, c.connected)),
        contains(('${custom.path}/config.json', true)),
      );

      final after = await ForgetConfigurationFolderUseCase(
        SilentLogger(),
        repository,
      ).call(param: custom.path);
      expect(
        after.map((c) => c.location),
        isNot(contains('${custom.path}/config.json')),
      );
      expect(
        jsonDecode(File('${custom.path}/config.json').readAsStringSync()),
        isEmpty,
      );
    },
  );

  test('keeping current never moves a working connection, only repairs a broken one', () async {
    final working = File('${home.path}/bin/unswitch')
      ..createSync(recursive: true);
    config()
      ..createSync(recursive: true)
      ..writeAsStringSync(jsonEncode({'unswitch': working.path}));
    final useCase = ConnectAgentsUseCase(SilentLogger(), repository);
    final keepCurrent = ConnectAgentsInput(
      ingestCommand: '${home.path}/elsewhere/unswitch',
      onlyWhenAlreadyConnected: true,
    );

    await useCase.call(param: keepCurrent);
    expect(jsonDecode(config().readAsStringSync())['unswitch'], working.path);

    working.deleteSync();
    await useCase.call(param: keepCurrent);
    expect(
      jsonDecode(config().readAsStringSync())['unswitch'],
      '${home.path}/elsewhere/unswitch',
    );
  });
}
