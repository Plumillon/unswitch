import 'dart:io';

import 'package:unswitch_core/unswitch_core.dart';
import 'package:unswitch_core/data.dart';

class SilentLogger implements Logger {
  @override
  void info(String message) {}

  @override
  void error(Object error, [StackTrace? stackTrace]) {}
}

class FixedClock implements Clock {
  final DateTime time;

  FixedClock(this.time);

  @override
  DateTime now() => time;
}

class FakeStdinDataSource implements StdinDataSource {
  final String payload;

  FakeStdinDataSource(this.payload);

  @override
  Future<String> readAll() async => payload;
}

/// An agent that reports every canonical event, payload is `event|session|cwd`.
class FullAdapter implements AgentAdapter {
  @override
  String? warningOutput(String message) => 'WARN:$message';

  @override
  AgentCapabilitiesEntity get capabilities => AgentCapabilitiesEntity(
    agent: 'agent-a',
    adapterVersion: '1.0.0',
    emits: EventType.values.toSet(),
  );

  @override
  NativeSignalDto? map({
    required String nativeEvent,
    required String payload,
    Map<String, String> environment = const {},
  }) {
    final parts = payload.split('|');
    return NativeSignalDto(
      type: EventType.values.byName(parts[0]),
      agent: 'agent-a',
      adapterVersion: '1.0.0',
      nativeSessionId: parts[1],
      workingDirectory: parts[2],
    );
  }
}

/// An agent that only reports its sessions and turn completion.
class TurnOnlyAdapter implements AgentAdapter {
  @override
  String? warningOutput(String message) => null;

  @override
  AgentCapabilitiesEntity get capabilities => const AgentCapabilitiesEntity(
    agent: 'agent-b',
    adapterVersion: '0.1.0',
    emits: {EventType.sessionStart, EventType.sessionEnd, EventType.agentDone},
  );

  @override
  NativeSignalDto? map({
    required String nativeEvent,
    required String payload,
    Map<String, String> environment = const {},
  }) => null;
}

Directory tempDataFolder() =>
    Directory.systemTemp.createTempSync('unswitch_test_');
