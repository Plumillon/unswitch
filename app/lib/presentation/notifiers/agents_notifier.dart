import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../core/di/use_case_providers.dart';
import 'states/agents_state.dart';

final agentsNotifierProvider = NotifierProvider<AgentsNotifier, AgentsState>(
  AgentsNotifier.new,
);

/// Which agent configurations on this machine report to Unswitch.
class AgentsNotifier extends Notifier<AgentsState> {
  /// How often new configurations (a new launcher profile) are connected,
  /// once the person has connected anything.
  static const Duration keepCurrentEvery = Duration(minutes: 30);

  @override
  AgentsState build() {
    final timer = Timer.periodic(keepCurrentEvery, (_) => keepCurrent());
    ref.onDispose(timer.cancel);
    // After build: the state must exist before the first check reads it.
    Future.microtask(keepCurrent);
    return AgentsState(ingestCommand: ref.watch(ingestCommandProvider));
  }

  Future<void> refresh() => _run(
    () => ref.read(getAgentConnectionsUseCaseProvider).execute(param: const []),
  );

  Future<void> connectAll() => _connect(onlyWhenAlreadyConnected: false);

  /// Connects new configurations and updates the hooks' path, only if the
  /// person already connected something: never a first connection.
  Future<void> keepCurrent() => ref.read(autoConnectAllowedProvider)
      ? _connect(onlyWhenAlreadyConnected: true)
      : refresh();

  Future<void> disconnectAll() => _run(
    () => ref.read(disconnectAgentsUseCaseProvider).execute(param: const []),
  );

  /// Adds a configuration folder by hand (a launcher Unswitch does not know)
  /// and connects it with the others.
  Future<void> addFolder(String folder) async {
    final command = state.ingestCommand ?? ref.read(ingestCommandProvider);
    if (command == null || folder.trim().isEmpty) return;
    await _run(
      () => ref
          .read(connectAgentsUseCaseProvider)
          .execute(
            param: ConnectAgentsInput(
              ingestCommand: command,
              extraLocations: [folder.trim()],
            ),
          ),
    );
  }

  Future<void> forgetFolder(String folder) => _run(
    () => ref
        .read(forgetConfigurationFolderUseCaseProvider)
        .execute(param: folder),
  );

  Future<bool> needsSetup() async {
    try {
      return await ref.read(needsSetupUseCaseProvider).execute(param: null);
    } catch (_) {
      return false;
    }
  }

  Future<void> _connect({required bool onlyWhenAlreadyConnected}) async {
    final command = state.ingestCommand ?? ref.read(ingestCommandProvider);
    if (command == null) return refresh();
    await _run(
      () => ref
          .read(connectAgentsUseCaseProvider)
          .execute(
            param: ConnectAgentsInput(
              ingestCommand: command,
              onlyWhenAlreadyConnected: onlyWhenAlreadyConnected,
            ),
          ),
    );
  }

  Future<void> _run(
    Future<List<AgentConnectionEntity>> Function() action,
  ) async {
    state = state.copyWith(busy: true);
    try {
      state = state.copyWith(connections: await action(), busy: false);
    } catch (_) {
      state = state.copyWith(busy: false);
    }
  }
}
