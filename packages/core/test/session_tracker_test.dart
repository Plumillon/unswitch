import 'package:test/test.dart';
import 'package:unswitch_core/unswitch_core.dart';

AgentEventEntity event(
  EventType type,
  String session,
  int minute, {
  String agent = 'agent-a',
}) => AgentEventEntity(
  timestamp: DateTime.utc(2026, 10, 20, 10, minute),
  type: type,
  agent: agent,
  sessionKey: '$agent:$session',
  project: 'p',
  adapterVersion: '1',
);

void main() {
  final now = DateTime.utc(2026, 10, 20, 11);
  const tracked = {'agent-a'};

  test('waits after done or needs_input, oldest first, latest reason', () {
    final queue = SessionTracker()
      ..add(event(EventType.agentNeedsInput, 's1', 5))
      ..add(event(EventType.agentDone, 's1', 8))
      ..add(event(EventType.agentDone, 's2', 1));

    final waiting = queue.waitingAt(now, tracked);
    expect(waiting.map((w) => w.sessionKey), ['agent-a:s2', 'agent-a:s1']);
    expect(waiting.last.reason, WaitReason.done);
    expect(waiting.last.since, DateTime.utc(2026, 10, 20, 10, 8));
  });

  test('human input and session end clear the wait', () {
    final queue = SessionTracker()
      ..add(event(EventType.agentDone, 's1', 1))
      ..add(event(EventType.humanInput, 's1', 2))
      ..add(event(EventType.agentDone, 's2', 1))
      ..add(event(EventType.sessionEnd, 's2', 3));
    expect(queue.waitingAt(now, tracked), isEmpty);
  });

  test('an older event arriving late does not reopen a wait', () {
    final queue = SessionTracker()
      ..add(event(EventType.humanInput, 's1', 5))
      ..add(event(EventType.agentDone, 's1', 4));
    expect(queue.waitingAt(now, tracked), isEmpty);
  });

  test('stale waits and untracked agents are left out', () {
    final queue = SessionTracker(staleAfter: const Duration(minutes: 30))
      ..add(event(EventType.agentDone, 's1', 10))
      ..add(event(EventType.agentDone, 's2', 45, agent: 'agent-b'));
    expect(queue.waitingAt(now, tracked), isEmpty);
    expect(queue.activeAgentsAt(now), {'agent-b'});
  });

  test('work after a decision clears the wait', () {
    final queue = SessionTracker()
      ..add(event(EventType.agentNeedsInput, 's1', 1))
      ..add(event(EventType.agentWorking, 's1', 2));
    expect(queue.waitingAt(now, tracked), isEmpty);
  });
}
