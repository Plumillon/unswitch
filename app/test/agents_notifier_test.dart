import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_adapters/unswitch_adapters.dart';
import 'package:unswitch_app/core/di/use_case_providers.dart';
import 'package:unswitch_app/presentation/notifiers/agents_notifier.dart';
import 'package:unswitch_core/data.dart';
import 'package:unswitch_core/unswitch_core.dart';

import 'support/fakes.dart';

void main() {
  late Directory home;
  late ProviderContainer container;
  late File settings;

  setUp(() {
    // A temporary home folder: this test never touches a real configuration.
    home = Directory.systemTemp.createTempSync('unswitch_agents_');
    settings = File('${home.path}/.claude/settings.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"model": "opus"}');
    final repository = AgentConnectionRepositoryImpl(
      ConfigFileDataSource(),
      registeredConnectors,
      {'HOME': home.path},
      FileDataSource(Directory('${home.path}/.unswitch')),
    );
    final logger = SilentLogger();
    container = ProviderContainer.test(
      overrides: [
        ingestCommandProvider.overrideWithValue(
          '/Applications/Unswitch.app/Contents/Helpers/unswitch',
        ),
        autoConnectAllowedProvider.overrideWithValue(true),
        connectAgentsUseCaseProvider.overrideWithValue(
          ConnectAgentsUseCase(logger, repository),
        ),
        disconnectAgentsUseCaseProvider.overrideWithValue(
          DisconnectAgentsUseCase(logger, repository),
        ),
        getAgentConnectionsUseCaseProvider.overrideWithValue(
          GetAgentConnectionsUseCase(logger, repository),
        ),
      ],
    );
  });
  tearDown(() => home.deleteSync(recursive: true));

  test('builds, and never connects a machine that did not opt in', () async {
    container.read(agentsNotifierProvider);
    await pumpEventQueue();
    final state = container.read(agentsNotifierProvider);
    expect(state.connections.single.connected, isFalse);
    expect(jsonDecode(settings.readAsStringSync()), {'model': 'opus'});
  });

  test('connect all, then disconnect all restores the settings', () async {
    container.read(agentsNotifierProvider);
    await pumpEventQueue();
    final notifier = container.read(agentsNotifierProvider.notifier);

    await notifier.connectAll();
    expect(
      container.read(agentsNotifierProvider).connections.single.connected,
      isTrue,
    );
    expect(settings.readAsStringSync(), contains('Contents/Helpers/unswitch'));

    await notifier.disconnectAll();
    expect(jsonDecode(settings.readAsStringSync()), {'model': 'opus'});
  });

  test('a development build reads, never writes on its own', () async {
    // Connected earlier with a missing executable: an installed app would
    // repair it; a development build leaves it alone.
    final repository = AgentConnectionRepositoryImpl(
      ConfigFileDataSource(),
      registeredConnectors,
      {'HOME': home.path},
    );
    await ConnectAgentsUseCase(
      SilentLogger(),
      repository,
    ).call(param: const ConnectAgentsInput(ingestCommand: '/gone/unswitch'));
    final before = settings.readAsStringSync();

    final logger = SilentLogger();
    final dev = ProviderContainer.test(
      overrides: [
        ingestCommandProvider.overrideWithValue(
          '/repo/build/Unswitch.app/Contents/Helpers/unswitch',
        ),
        autoConnectAllowedProvider.overrideWithValue(false),
        connectAgentsUseCaseProvider.overrideWithValue(
          ConnectAgentsUseCase(logger, repository),
        ),
        getAgentConnectionsUseCaseProvider.overrideWithValue(
          GetAgentConnectionsUseCase(logger, repository),
        ),
      ],
    );
    dev.read(agentsNotifierProvider);
    await pumpEventQueue();
    expect(settings.readAsStringSync(), before);
    expect(
      dev.read(agentsNotifierProvider).connections.single.connected,
      isTrue,
    );
  });
}
