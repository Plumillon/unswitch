import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/presentation/notifiers/states/attention_state.dart';
import 'package:unswitch_app/presentation/notifiers/states/settings_state.dart';
import 'package:unswitch_app/presentation/formatters/menu_formatter.dart';
import 'package:unswitch_core/unswitch_core.dart';

WaitingQueueEntity queue(
  List<WaitingSessionEntity> sessions, {
  List<String> excluded = const [],
}) => WaitingQueueEntity(
  sessions: sessions,
  quality: excluded.isEmpty ? DataQuality.complete : DataQuality.partial,
  excludedAgents: excluded,
  asOf: DateTime.utc(2026, 10, 26, 12),
);

PaceEntity pace({
  int minutes = 60,
  double? perHour = 2,
  int open = 2,
  int decisions = 4,
}) => PaceEntity(
  activeTime: Duration(minutes: minutes),
  switchesPerHour: MetricResultEntity.complete(perHour),
  openSessions: open,
  decisions: MetricResultEntity.complete(decisions),
);

List<String> labels(MenuModel model) => [
  for (final line in model.lines) line.isSeparator ? '---' : line.label,
];

void main() {
  const formatter = MenuFormatter();

  test('nothing waiting: resting glyph, reassuring line', () {
    final model = formatter.format(
      AttentionState(queue: queue([]), pace: pace()),
    );
    expect(model.somethingReady, isFalse);
    expect(labels(model).first, 'Nothing needs you right now');
  });

  test('waiting sessions: ready glyph, no count, no timers', () {
    final model = formatter.format(
      AttentionState(
        queue: queue([
          WaitingSessionEntity(
            sessionKey: 'claude-code:a',
            agent: 'claude-code',
            project: '3f9a12ffffffffff',
            reason: WaitReason.done,
            since: DateTime.utc(2026, 10, 26, 11),
          ),
          WaitingSessionEntity(
            sessionKey: 'claude-code:b',
            agent: 'claude-code',
            project: '81c0deffffffffff',
            reason: WaitReason.needsInput,
            since: DateTime.utc(2026, 10, 26, 11, 30),
          ),
        ]),
        pace: pace(),
      ),
    );
    expect(model.somethingReady, isTrue);
    expect(labels(model).take(3), [
      'Ready when you are',
      'claude-code · 3f9a12 · finished',
      'claude-code · 81c0de · needs a decision',
    ]);
    expect(labels(model).join('\n'), isNot(contains('min ·')));
  });

  test('a calm pace shows only the figures', () {
    final model = formatter.format(
      AttentionState(queue: queue([]), pace: pace(perHour: 3)),
    );
    expect(
      labels(model)
          .skipWhile((l) => l != 'Your pace today')
          .takeWhile((l) => l != '---')
          .toList(),
      [
        'Your pace today',
        '3 switches an hour, about one every 20 min',
        '4 decisions asked today',
        '2 sessions open',
      ],
    );
  });

  test(
    'switching faster than resuming adds the study and permission to slow down',
    () {
      final model = formatter.format(
        AttentionState(queue: queue([]), pace: pace(perHour: 8, open: 5)),
      );
      expect(
        labels(model),
        containsAllInOrder([
          '8 switches an hour, about one every 7 min',
          'Getting back into a task takes 10 to 15 min',
          '(Parnin and Rugaber, 2011)',
          'Slower is fine: agents can wait',
          '5 sessions open',
          '3 at once was the most common setup in one study',
          '(Long et al., ParallelPilot, 2026)',
        ]),
      );
    },
  );

  test('too early in the day: no rate', () {
    final model = formatter.format(
      AttentionState(queue: queue([]), pace: pace(minutes: 20, perHour: 30)),
    );
    expect(labels(model), contains('Too early to tell'));
    expect(labels(model).join(), isNot(contains('switches an hour')));
  });

  test('agents that cannot be followed are named', () {
    final model = formatter.format(
      AttentionState(queue: queue([], excluded: ['agent-b'])),
    );
    expect(labels(model), contains('Not followed: agent-b'));
  });

  test('identical states give equal models, so the menu is not redrawn', () {
    final state = AttentionState(queue: queue([]), pace: pace());
    expect(formatter.format(state), formatter.format(state));
  });

  test('decision count wording, and the agents it leaves out', () {
    List<String> pace0(int count) => labels(
      formatter.format(
        AttentionState(
          queue: queue([]),
          pace: pace(decisions: count),
        ),
      ),
    );
    expect(pace0(0), contains('No decisions asked today'));
    expect(pace0(1), contains('1 decision asked today'));

    final partial = formatter.format(
      AttentionState(
        queue: queue([]),
        pace: PaceEntity(
          activeTime: const Duration(minutes: 10),
          switchesPerHour: const MetricResultEntity.complete(0),
          openSessions: 1,
          decisions: const MetricResultEntity(
            value: 2,
            quality: DataQuality.partial,
            excludedAgents: ['agent-b'],
          ),
        ),
      ),
    );
    expect(
      labels(partial),
      contains('2 decisions asked today (without agent-b)'),
    );
  });

  test('open at login: a checkbox when supported, nothing otherwise', () {
    final state = AttentionState(queue: queue([]), pace: pace());
    expect(
      formatter
          .format(state)
          .lines
          .where((l) => l.action == MenuAction.toggleLaunchAtLogin),
      isEmpty,
    );

    final line = formatter
        .format(state, const SettingsState(launchAtLogin: true))
        .lines
        .firstWhere((l) => l.action == MenuAction.toggleLaunchAtLogin);
    expect(line.label, 'Open at login');
    expect(line.action, MenuAction.toggleLaunchAtLogin);
    expect(line.checked, isTrue);
  });

  LoadEntity load(LoadLevel level, Set<LoadSignal> signals) => LoadEntity(
    settings: LoadSettingsEntity.studyDefaults,
    level: level,
    signals: signals,
    isMeaningful: true,
    observed: const Duration(minutes: 40),
    switches: 24,
    switchesPerHour: 36,
    openSessions: 3,
  );

  test('overloaded wins the glyph, even with something ready', () {
    final ready = WaitingSessionEntity(
      sessionKey: 'claude-code:a',
      agent: 'claude-code',
      project: 'aaaaaa',
      reason: WaitReason.done,
      since: DateTime.utc(2026),
    );
    expect(
      formatter.format(AttentionState(queue: queue([ready]))).glyph,
      TrayGlyph.ready,
    );
    expect(
      formatter
          .format(
            AttentionState(
              queue: queue([ready]),
              load: load(LoadLevel.overloaded, {
                LoadSignal.fastSwitching,
                LoadSignal.veryFastSwitching,
              }),
            ),
          )
          .glyph,
      TrayGlyph.overloaded,
    );
  });

  test('the load line explains itself and gives permission to slow down', () {
    final model = formatter.format(
      AttentionState(
        queue: queue([]),
        load: load(LoadLevel.overloaded, {
          LoadSignal.fastSwitching,
          LoadSignal.veryFastSwitching,
        }),
      ),
    );
    expect(
      labels(model),
      containsAllInOrder([
        'Load: overloaded',
        '24 switches in the last 40 min, one every 100 s',
        'Slower is fine: agents can wait',
      ]),
    );
  });

  test('history and settings are always in the menu', () {
    final actions = formatter
        .format(AttentionState(queue: queue([])))
        .lines
        .map((l) => l.action)
        .whereType<MenuAction>();
    expect(
      actions,
      containsAll([MenuAction.openHistory, MenuAction.openSettings]),
    );
  });
}
