import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:unswitch_core/unswitch_core.dart';

import '../formatters/level_formatter.dart';
import '../notifiers/agents_notifier.dart';
import '../notifiers/settings_notifier.dart';
import '../notifiers/states/welcome_state.dart';
import '../notifiers/welcome_notifier.dart';
import 'fitted_page.dart';
import 'level_view.dart';
import 'palette.dart';
import 'settings_view.dart';

/// First launch, one step at a time. Each step says one thing and has one
/// main button; Back is always there after the first.
class WelcomeView extends ConsumerWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = UnswitchPalette.of(context);
    final welcome = ref.watch(welcomeNotifierProvider);
    final notifier = ref.read(welcomeNotifierProvider.notifier);
    final step = welcome.step;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: _StepDots(step: step, palette: palette),
        ),
        Expanded(
          // The step dots above (31) and the buttons below (68).
          child: FitChrome(
            height: 99,
            child: FittedPage(
              key: ValueKey(step),
              padding: const EdgeInsets.fromLTRB(36, 24, 36, 28),
              children: switch (step) {
                WelcomeStep.welcome => _welcome(palette),
                WelcomeStep.connect => _connect(ref, palette),
                WelcomeStep.notifications => _notifications(welcome, palette),
                WelcomeStep.howToRead => _howToRead(palette),
                WelcomeStep.ready => _ready(ref, welcome, palette),
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 36, 24),
          child: Row(
            children: [
              if (step == WelcomeStep.welcome)
                _Quiet(
                  key: const ValueKey('welcome-skip'),
                  label: 'Skip',
                  onPressed: notifier.finish,
                )
              else
                _Quiet(
                  key: const ValueKey('welcome-back'),
                  label: 'Back',
                  onPressed: notifier.back,
                ),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: _actions(ref, welcome),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _title(String text, UnswitchPalette palette) => Text(
    text,
    textAlign: TextAlign.center,
    style: unswitchText(
      26,
      weight: 800,
      letterSpacing: -0.5,
      color: palette.ink,
    ),
  );

  Widget _lead(String text, UnswitchPalette palette) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: unswitchText(15, height: 1.5, color: palette.secondaryInk),
    ),
  );

  List<Widget> _welcome(UnswitchPalette palette) => [
    const Center(child: Gauge(state: LevelState.busy, width: 200)),
    const SizedBox(height: 12),
    _title('Welcome to Unswitch', palette),
    _lead(
      'It tells you, calmly, when you switch between agents faster than you '
      'can settle into a task.',
      palette,
    ),
    const SizedBox(height: 28),
    SettingsCard(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline, size: 18, color: palette.ink),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Your prompts never leave this Mac and are never stored. '
                  'Unswitch only notes who sent each one: you or an agent.',
                  style: unswitchText(14, height: 1.5, color: palette.ink),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  ];

  /// The agents Unswitch supports, in the order shown, with their names.
  static const _agents = {
    'claude-code': 'Claude Code',
    'codex': 'Codex',
    'cursor': 'Cursor',
  };

  /// Each agent once: connected, found (not connected yet), or not on this
  /// Mac. An agent with several configurations (profiles) is one row.
  static List<(String, String?)> agentRows(List<AgentConnectionEntity> all) => [
    for (final agent in {..._agents.keys, ...all.map((c) => c.agent)})
      (
        _agents[agent] ?? agent,
        !all.any((c) => c.agent == agent)
            ? null
            : all.where((c) => c.agent == agent).every((c) => c.connected)
            ? 'Connected'
            : 'Found',
      ),
  ];

  List<Widget> _connect(WidgetRef ref, UnswitchPalette palette) {
    final agents = ref.watch(agentsNotifierProvider);
    final connected = agents.connections.where((c) => c.connected).toList();
    final nextSteps = {
      for (final c in connected)
        if (c.nextStep != null) '${c.nextStep}.',
    };
    final setUp = ref.watch(welcomeNotifierProvider).connected;
    final note = unswitchText(13, height: 1.5, color: palette.secondaryInk);
    final rows = agentRows(agents.connections);
    return [
      _title('Connect your agents', palette),
      _lead(
        agents.ingestCommand == null
            ? 'This copy of Unswitch has no command-line tool to connect '
                  'with. Install the app from its disk image.'
            : 'Unswitch adds a small hook to each agent, so it knows when you '
                  'send a prompt.',
        palette,
      ),
      const SizedBox(height: 20),
      SettingsCard(
        children: [
          for (final (i, (name, status)) in rows.indexed)
            Container(
              constraints: const BoxConstraints(minHeight: 52),
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: palette.gridline)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: unswitchText(
                        15,
                        color: status == null
                            ? palette.secondaryInk
                            : palette.ink,
                      ),
                    ),
                  ),
                  if (status == 'Connected')
                    const HintLabel(hint: FigureHint.ok, text: 'Connected')
                  else
                    Text(status ?? 'Not on this Mac', style: note),
                ],
              ),
            ),
        ],
      ),
      if (setUp) ...[
        const SizedBox(height: 12),
        Text(
          agents.connections.isEmpty
              ? 'No agent found on this Mac yet. Connect later in Settings.'
              : 'Sessions already open pick this up by themselves. Add an '
                    'agent later in Settings.',
          style: note,
        ),
        for (final step in nextSteps)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              step,
              style: unswitchText(13, weight: 600, color: palette.ink),
            ),
          ),
      ],
    ];
  }

  List<Widget> _notifications(
    WelcomeState welcome,
    UnswitchPalette palette,
  ) => [
    _title('Allow notifications', palette),
    _lead(
      'When you are overloaded, Unswitch tells you as you send your next '
      'prompt. A notification makes sure you see it.',
      palette,
    ),
    const SizedBox(height: 20),
    Center(
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.gridline),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22111827),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Semantics(
          label: 'Example notification',
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.speed, size: 20, color: palette.onAccent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Unswitch: you are overloaded',
                      style: unswitchText(13, weight: 700, color: palette.ink),
                    ),
                    Text(
                      'Stop for 5′, then pick one.',
                      style: unswitchText(13, color: palette.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    const SizedBox(height: 12),
    Text(
      'At most once an hour. Never for Calm or Busy.',
      textAlign: TextAlign.center,
      style: unswitchText(13, color: palette.secondaryInk),
    ),
    if (welcome.notificationsAllowed == false)
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          'Notifications are off: turn them on in System Settings, '
          'Notifications, Unswitch.',
          textAlign: TextAlign.center,
          style: unswitchText(13, weight: 600, color: palette.ink),
        ),
      ),
  ];

  /// A busy hour: switching faster than a task takes to resume.
  static const LoadEntity _example = LoadEntity(
    settings: LoadSettingsEntity.studyDefaults,
    level: LoadLevel.stretched,
    signals: {LoadSignal.fastSwitching},
    isMeaningful: true,
    observed: Duration(minutes: 60),
    switches: 9,
    switchesPerHour: 9,
    openSessions: 3,
    longestGap: Duration(minutes: 7),
    sinceLastPrompt: Duration(minutes: 3),
  );

  List<Widget> _howToRead(UnswitchPalette palette) {
    Widget badge(int n) => Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: palette.accent, shape: BoxShape.circle),
      child: Text(
        '$n',
        style: unswitchText(12, weight: 700, color: palette.onAccent),
      ),
    );
    Widget note(int n, String title, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          badge(n),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: unswitchText(14, weight: 700, color: palette.ink),
                ),
                Text(
                  text,
                  style: unswitchText(
                    13,
                    height: 1.45,
                    color: palette.secondaryInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final example = const LevelFormatter().format(_example)!;
    final switches = example.figures.first;
    final mini = Container(
      width: 220,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.gridline),
      ),
      child: Column(
        children: [
          Gauge(state: example.state, width: 130),
          Text(
            example.word,
            style: unswitchText(
              26,
              weight: 800,
              letterSpacing: -0.6,
              color: palette.ink,
            ),
          ),
          Text(
            example.action,
            style: unswitchText(12, weight: 600, color: palette.ink),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: palette.gridline)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    switches.value,
                    style: unswitchText(18, weight: 800, color: palette.ink),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'switches',
                        style: unswitchText(
                          11,
                          weight: 600,
                          color: palette.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      MeterBar(meter: switches.meter, hint: switches.hint),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                HintLabel(hint: switches.hint, text: switches.hintText),
              ],
            ),
          ),
        ],
      ),
    );
    return [
      Text(
        'How to read it',
        key: const ValueKey('welcome-how-to-read'),
        textAlign: TextAlign.center,
        style: unswitchText(
          26,
          weight: 800,
          letterSpacing: -0.5,
          color: palette.ink,
        ),
      ),
      const SizedBox(height: 22),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The example, numbered where each note points.
          Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(padding: const EdgeInsets.only(left: 11), child: mini),
              Positioned(left: 0, top: 40, child: badge(1)),
              Positioned(left: 0, top: 128, child: badge(2)),
              Positioned(left: 0, top: 168, child: badge(3)),
            ],
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                children: [
                  note(
                    1,
                    'Your level',
                    'Calm, Busy or Overloaded, over the last hour.',
                  ),
                  note(2, 'One thing to do', 'Calm needs nothing from you.'),
                  note(
                    3,
                    'Why',
                    'Each figure has a mark for its limit. Past the mark, it '
                        'says “a lot”.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 28),
      Text.rich(
        TextSpan(
          style: unswitchText(14, color: palette.ink),
          children: [
            const TextSpan(text: 'Click '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                width: 34,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.segment,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Image.asset(
                  'assets/tray/busy.png',
                  width: 18,
                  height: 18,
                  color: palette.ink,
                  semanticLabel: 'the gauge',
                ),
              ),
            ),
            const TextSpan(text: ' in the menu bar to see it any time.'),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    ];
  }

  List<Widget> _ready(
    WidgetRef ref,
    WelcomeState welcome,
    UnswitchPalette palette,
  ) {
    final settings = ref.watch(settingsNotifierProvider);
    final settingsNotifier = ref.read(settingsNotifierProvider.notifier);
    final minutes = (settings.load ?? LoadSettingsEntity.studyDefaults)
        .minimumActiveMinutes;
    final connected = ref
        .watch(agentsNotifierProvider)
        .connections
        .any((c) => c.connected);
    return [
      _title('You are set', palette),
      _lead(
        'Unswitch starts saying something after $minutes minutes of work.',
        palette,
      ),
      const SizedBox(height: 20),
      SettingsCard(
        children: [
          SwitchRow(
            key: const ValueKey('welcome-fatigue'),
            label: 'Ask how tired I feel',
            note: 'Once a day, from 17:00',
            value: settings.load?.fatigueCheckIn ?? true,
            onChanged: settings.load == null
                ? null
                : (on) => settingsNotifier.setFatigueCheckIn(on),
            last: settings.launchAtLogin == null,
          ),
          if (settings.launchAtLogin != null)
            SwitchRow(
              key: const ValueKey('welcome-login'),
              label: 'Open at login',
              value: settings.launchAtLogin!,
              onChanged: (_) => settingsNotifier.toggleLaunchAtLogin(),
              last: true,
            ),
        ],
      ),
      if (connected) ...[
        const SizedBox(height: 12),
        SettingsCard(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 64),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Try a warning',
                          style: unswitchText(15, color: palette.ink),
                        ),
                        Text(
                          switch (welcome.testSent) {
                            null =>
                              'Your next prompt, in any session, gets one',
                            true => 'Ready: send a prompt in any session',
                            false => 'The test could not be prepared',
                          },
                          style: unswitchText(13, color: palette.secondaryInk),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    key: const ValueKey('welcome-test'),
                    onPressed: welcome.testSent == true
                        ? null
                        : ref.read(welcomeNotifierProvider.notifier).sendTest,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Send a test'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ];
  }

  /// The step's main button, on the right.
  List<Widget> _actions(WidgetRef ref, WelcomeState welcome) {
    final notifier = ref.read(welcomeNotifierProvider.notifier);
    final agents = ref.watch(agentsNotifierProvider);
    Widget primary(String key, String label, VoidCallback? onPressed) =>
        SizedBox(
          height: 44,
          child: FilledButton(
            key: ValueKey(key),
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(label),
          ),
        );
    return switch (welcome.step) {
      WelcomeStep.welcome => [
        primary('welcome-next', 'Get started', notifier.next),
      ],
      WelcomeStep.connect =>
        welcome.connected || agents.ingestCommand == null
            ? [primary('welcome-next', 'Continue', notifier.next)]
            : [
                primary('welcome-connect', switch (agentRows(agents.connections)
                    .where((r) => r.$2 != null)
                    .length) {
                  0 => 'Connect',
                  1 => 'Connect 1 agent',
                  final n => 'Connect $n agents',
                }, agents.busy ? null : notifier.connect),
              ],
      WelcomeStep.notifications =>
        welcome.notificationsAllowed == null
            ? [
                _Quiet(
                  key: const ValueKey('welcome-not-now'),
                  label: 'Not now',
                  onPressed: notifier.next,
                ),
                primary(
                  'welcome-allow',
                  'Allow notifications',
                  notifier.allowNotifications,
                ),
              ]
            : [primary('welcome-next', 'Continue', notifier.next)],
      WelcomeStep.howToRead => [
        primary('welcome-next', 'Continue', notifier.next),
      ],
      WelcomeStep.ready => [primary('welcome-done', 'Done', notifier.finish)],
    };
  }
}

/// A secondary choice: plain text, full height.
class _Quiet extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _Quiet({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: TextButton(
      onPressed: onPressed,
      child: Text(
        label,
        style: unswitchText(
          14,
          weight: 600,
          color: UnswitchPalette.of(context).secondaryInk,
        ),
      ),
    ),
  );
}

/// Where the person is in the walkthrough.
class _StepDots extends StatelessWidget {
  final WelcomeStep step;
  final UnswitchPalette palette;

  const _StepDots({required this.step, required this.palette});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Step ${step.index + 1} of ${WelcomeStep.values.length}',
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final s in WelcomeStep.values)
          Container(
            width: s == step ? 18 : 7,
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: s == step ? palette.ink : palette.baseline,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    ),
  );
}
