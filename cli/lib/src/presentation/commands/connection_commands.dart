import 'dart:io';

import 'package:args/args.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../di/injector.dart';

/// `unswitch connect|disconnect|status [--config-dir DIR]...`
class ConnectionCommand {
  final String name;

  ConnectionCommand(this.name);

  final ArgParser _parser = ArgParser()
    ..addMultiOption(
      'config-dir',
      help:
          'Another agent configuration folder (an extra Claude Code profile).',
    )
    ..addOption(
      'binary',
      help: 'The unswitch executable hooks call. Default: this one.',
    );

  Future<int> run(List<String> arguments) async {
    final ArgResults options;
    try {
      options = _parser.parse(arguments);
    } on FormatException catch (error) {
      stderr.writeln('${error.message}\n${_parser.usage}');
      return 64;
    }
    final folders = options.multiOption('config-dir');
    final injector = Injector();
    try {
      final List<AgentConnectionEntity> connections;
      switch (name) {
        case 'connect':
          final binary =
              options.option('binary') ?? Platform.resolvedExecutable;
          if (!binary.endsWith('/unswitch')) {
            stderr.writeln(
              'Run the installed unswitch, or name it with --binary: hooks '
              'must call it, not $binary.',
            );
            return 64;
          }
          connections = await injector.connectAgentsUseCase().execute(
            param: ConnectAgentsInput(
              ingestCommand: binary,
              extraLocations: folders,
            ),
          );
        case 'disconnect':
          connections = await injector.disconnectAgentsUseCase().execute(
            param: folders,
          );
        default:
          connections = await injector.getAgentConnectionsUseCase().execute(
            param: folders,
          );
      }
      _print(connections);
      return 0;
    } catch (_) {
      return 1;
    }
  }

  void _print(List<AgentConnectionEntity> connections) {
    if (connections.isEmpty) {
      stdout.writeln('No agent configuration found on this machine.');
      return;
    }
    final home = Platform.environment['HOME'] ?? '';
    for (final connection in connections) {
      final location = home.isNotEmpty && connection.location.startsWith(home)
          ? '~${connection.location.substring(home.length)}'
          : connection.location;
      final state = connection.connected ? 'connected' : 'not connected';
      stdout.writeln('${connection.agent}  $state  $location');
    }
    if (name == 'connect' && connections.any((c) => !c.connected)) {
      stdout.writeln(
        'A configuration that could not be read was left untouched.',
      );
    }
    if (name == 'connect' && connections.any((c) => c.connected)) {
      stdout.writeln(
        'Open sessions pick this up by themselves: no restart needed.',
      );
    }
  }
}
