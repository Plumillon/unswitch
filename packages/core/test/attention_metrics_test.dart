import 'package:test/test.dart';
import 'package:unswitch_core/unswitch_core.dart';

AgentEventEntity event(EventType type, int minute) => AgentEventEntity(
  timestamp: DateTime.utc(2026, 10, 20, 10, minute),
  type: type,
  agent: 'agent-a',
  sessionKey: 'agent-a:s1',
  project: 'p',
  adapterVersion: '1',
);

void main() {
  const metrics = AttentionMetrics();

  test('a decision answered in a dialog ends at agent.working', () {
    final latencies = metrics.latencies([
      event(EventType.agentNeedsInput, 0),
      event(EventType.agentWorking, 2),
      event(EventType.agentDone, 5),
      event(EventType.humanInput, 9),
    ]);
    expect(latencies, [const Duration(minutes: 2), const Duration(minutes: 4)]);
  });

  test('without agent.working, a decision ends at the next prompt', () {
    final latencies = metrics.latencies([
      event(EventType.agentNeedsInput, 0),
      event(EventType.humanInput, 7),
    ]);
    expect(latencies, [const Duration(minutes: 7)]);
  });

  test('agent.working does not answer a finished turn', () {
    final latencies = metrics.latencies([
      event(EventType.agentDone, 0),
      event(EventType.agentWorking, 1),
      event(EventType.humanInput, 3),
    ]);
    expect(latencies, [const Duration(minutes: 3)]);
  });
}
