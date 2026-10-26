import 'dart:convert';

import '../../../core/mappers/mapper.dart';
import '../../../domain/entities/agent_event_entity.dart';
import '../../../domain/entities/event_type.dart';

/// One `events.jsonl` line ↔ one event.
class AgentEventMapper implements Mapper<String, AgentEventEntity> {
  static const Map<EventType, String> _names = {
    EventType.sessionStart: 'session.start',
    EventType.sessionEnd: 'session.end',
    EventType.humanInput: 'human.input',
    EventType.agentNeedsInput: 'agent.needs_input',
    EventType.agentDone: 'agent.done',
    EventType.agentWorking: 'agent.working',
  };

  const AgentEventMapper();

  /// Throws [FormatException] on a line it cannot read.
  @override
  AgentEventEntity mapFrom(String from) {
    final json = jsonDecode(from);
    if (json is! Map<String, Object?>) {
      throw const FormatException('Event record is not an object');
    }
    final name = json['event'];
    final type = _names.entries
        .where((entry) => entry.value == name)
        .map((entry) => entry.key)
        .firstOrNull;
    if (type == null) throw FormatException('Unknown event: $name');
    return AgentEventEntity(
      timestamp: DateTime.parse(_string(json, 'ts')).toUtc(),
      type: type,
      agent: _string(json, 'agent'),
      sessionKey: _string(json, 'session_key'),
      project: _string(json, 'project'),
      adapterVersion: _string(json, 'adapter_version'),
      schemaVersion: (json['schema_version'] as num?)?.toInt() ?? 1,
    );
  }

  @override
  String mapTo(AgentEventEntity to) => jsonEncode({
    'ts': _utcMillis(to.timestamp),
    'event': _names[to.type],
    'agent': to.agent,
    'session_key': to.sessionKey,
    'project': to.project,
    'adapter_version': to.adapterVersion,
    'schema_version': to.schemaVersion,
  });

  static String _utcMillis(DateTime time) =>
      DateTime.fromMillisecondsSinceEpoch(
        time.millisecondsSinceEpoch,
        isUtc: true,
      ).toIso8601String();

  static String _string(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! String) throw FormatException('Missing $key');
    return value;
  }
}
