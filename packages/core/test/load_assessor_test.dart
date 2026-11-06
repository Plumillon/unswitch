import 'package:test/test.dart';
import 'package:unswitch_core/unswitch_core.dart';

final now = DateTime.utc(2026, 10, 27, 12);

AgentEventEntity at(
  int minutesAgo,
  EventType type,
  String session, {
  String agent = 'agent-a',
}) => AgentEventEntity(
  timestamp: now.subtract(Duration(minutes: minutesAgo)),
  type: type,
  agent: agent,
  sessionKey: '$agent:$session',
  project: 'p',
  adapterVersion: '1',
);

/// Prompts every [every] minutes over the last [span] minutes, alternating
/// between [sessions] sessions.
List<AgentEventEntity> prompts({
  required int span,
  required int every,
  int sessions = 2,
}) => [
  for (var m = span, i = 0; m >= 0; m -= every, i++)
    at(m, EventType.humanInput, 's${i % sessions}'),
];

LoadEntity assess(
  List<AgentEventEntity> events, {
  LoadSettingsEntity settings = LoadSettingsEntity.studyDefaults,
}) => const LoadAssessor().assess(
  events,
  now: now,
  settings: settings,
  switchingAgents: {'agent-a'},
);

void main() {
  test('says nothing before 20 minutes of activity', () {
    final load = assess(prompts(span: 15, every: 1));
    expect(load.isMeaningful, isFalse);
    expect(load.level, LoadLevel.steady);
  });

  test('the pause going on: time since the last typed prompt', () {
    final load = assess([
      ...prompts(span: 60, every: 15, sessions: 1),
      // An agent's turn after the last prompt is not the person's.
      at(-0, EventType.agentDone, 's0'),
    ]);
    expect(load.sinceLastPrompt, Duration.zero);
    expect(
      assess([
        at(40, EventType.humanInput, 's0'),
        at(3, EventType.agentDone, 's0'),
      ]).sinceLastPrompt,
      const Duration(minutes: 40),
    );
    expect(assess([at(5, EventType.agentDone, 's0')]).sinceLastPrompt, isNull);
  });

  test('steady: a switch every 15 minutes', () {
    final load = assess(prompts(span: 60, every: 15));
    expect(load.level, LoadLevel.steady);
    expect(load.switchesPerHour, closeTo(4, 0.01));
  });

  test('prompts per hour: typed prompts only, never a signal', () {
    // 5 prompts in one session over 60 minutes, then an agent's turns.
    final load = assess([
      ...prompts(span: 60, every: 15, sessions: 1),
      at(10, EventType.agentDone, 's0'),
      at(5, EventType.agentWorking, 's0'),
      // An agent that cannot report prompts is not counted.
      at(30, EventType.humanInput, 'x', agent: 'agent-b'),
    ]);
    expect(load.prompts, 5);
    expect(load.promptsPerHour, closeTo(5, 0.01));
    expect(load.switches, 0);
    expect(load.level, LoadLevel.steady);
  });

  test('a pause runs from the last prompt, whatever the agents do', () {
    // Prompts every 3 minutes for 45 minutes, then the person leaves:
    // the agent keeps working and finishing, nobody types for 15 minutes.
    final load = assess([
      ...prompts(span: 60, every: 3).where(
        (e) => now.difference(e.timestamp) >= const Duration(minutes: 15),
      ),
      at(14, EventType.agentWorking, 's0'),
      at(10, EventType.agentDone, 's0'),
      at(6, EventType.agentWorking, 's1'),
      at(2, EventType.agentDone, 's1'),
    ]);
    expect(load.longestGap, const Duration(minutes: 15));
    expect(load.signals, isNot(contains(LoadSignal.noBreak)));
  });

  test('stretched: a switch every 8 minutes, with breaks', () {
    final load = assess(prompts(span: 56, every: 8));
    expect(load.signals, {LoadSignal.fastSwitching});
    expect(load.level, LoadLevel.stretched);
  });

  test('overloaded: a switch every 2 minutes for 20 minutes', () {
    final load = assess(prompts(span: 20, every: 2));
    expect(load.switchesPerHour, closeTo(30, 0.01));
    expect(load.signals, contains(LoadSignal.veryFastSwitching));
    expect(load.level, LoadLevel.overloaded);
  });

  test(
    'no break over the whole hour is a signal; a 5-minute gap is a break',
    () {
      // One session only: no switches. A prompt every 4 minutes for an hour.
      final busy = assess(prompts(span: 60, every: 4, sessions: 1));
      expect(busy.signals, {LoadSignal.noBreak});
      expect(busy.level, LoadLevel.stretched);

      final rested = assess(prompts(span: 60, every: 5, sessions: 1));
      expect(rested.signals, isEmpty);
    },
  );

  test('overloaded: two stretched signals at once', () {
    final load = assess([
      ...prompts(span: 60, every: 4, sessions: 1),
      for (var s = 0; s < 5; s++) at(30, EventType.sessionStart, 'open$s'),
    ]);
    expect(load.signals, {LoadSignal.noBreak, LoadSignal.manySessions});
    expect(load.level, LoadLevel.overloaded);
  });

  test('switches of an agent without human.input are left out, and named', () {
    final load = assess([
      ...prompts(span: 30, every: 2),
      at(10, EventType.agentDone, 'b1', agent: 'agent-b'),
    ]);
    expect(load.excludedAgents, ['agent-b']);
  });

  test('the person\'s settings change the level', () {
    final events = prompts(span: 56, every: 8);
    expect(
      assess(
        events,
        settings: LoadSettingsEntity.studyDefaults.copyWith(
          stretchedSwitchesPerHour: 10,
        ),
      ).level,
      LoadLevel.steady,
    );
  });

  test('settings validity', () {
    expect(LoadSettingsEntity.studyDefaults.isValid, isTrue);
    expect(
      LoadSettingsEntity.studyDefaults
          .copyWith(overloadedSwitchesPerHour: 6)
          .isValid,
      isFalse,
    );
    expect(
      LoadSettingsEntity.studyDefaults.copyWith(breakMinutes: 0).isValid,
      isFalse,
    );
  });

  test('the longest gap is reported once a whole window is seen', () {
    expect(assess(prompts(span: 30, every: 2)).longestGap, isNull);
    expect(
      assess(prompts(span: 60, every: 4, sessions: 1)).longestGap,
      const Duration(minutes: 4),
    );
  });
}
