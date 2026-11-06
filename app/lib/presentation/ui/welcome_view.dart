import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:unswitch_core/unswitch_core.dart';

import '../formatters/level_formatter.dart';
import '../notifiers/agents_notifier.dart';
import '../notifiers/settings_notifier.dart';
import '../notifiers/states/welcome_state.dart';
import '../notifiers/welcome_notifier.dart';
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(36, 24, 36, 12),
            children: switch (step) {
              WelcomeStep.welcome => _welcome(palette),
              WelcomeStep.connect => _connect(ref, palette),
              WelcomeStep.notifications => _notifications(welcome, palette),
              WelcomeStep.howToRead => _howToRead(palette),
              WelcomeStep.ready => _ready(ref, welcome, palette),
            },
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

  List<Widget> _connect(WidgetRef ref, UnswitchPalette palette) {
    final agents = ref.watch(agentsNotifierProvider);
    final connected = agents.connections.where((c) => c.connected).toList();
    final nextSteps = {
      for (final c in connected)
        if (c.nextStep != null) '${c.nextStep}.',
    };
    final setUp = ref.watch(welcomeNotifierProvider).connected;
    final note = unswitchText(13, height: 1.5, color: palette.secondaryInk);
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
      if (agents.connections.isNotEmpty)
        SettingsCard(
          children: [
            for (final (i, c) in agents.connections.indexed)
              Container(
                constraints: const BoxConstraints(minHeight: 50),
                decoration: BoxDecoration(
                  border: i == agents.connections.length - 1
                      ? null
                      : Border(bottom: BorderSide(color: palette.gridline)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.agent,
                        style: unswitchText(15, color: palette.ink),
                      ),
                    ),
                    if (c.connected)
                      const HintLabel(hint: FigureHint.ok, text: 'Connected')
                    else
                      Text('Found', style: note),
                  ],
                ),
              ),
          ],
        ),
      if (setUp) ...[
        const SizedBox(height: 12),
        Text(
          agents.connections.isEmpty
              ? 'No agent found on this Mac yet: Claude Code, Codex and '
                    'Cursor are supported. Connect later in Settings.'
              : 'Connected ${connected.length} of '
                    '${agents.connections.length} configurations. Open '
                    'sessions pick this up by themselves.',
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
    Widget note(int n, String title, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.accent,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$n',
              style: unswitchText(12, weight: 700, color: palette.onAccent),
            ),
          ),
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
      const SizedBox(height: 16),
      note(1, 'Your level', 'Calm, Busy or Overloaded, over the last hour.'),
      note(2, 'One thing to do', 'Calm needs nothing from you.'),
      note(
        3,
        'Why',
        'Each figure has a mark for its limit. Past the mark, it says '
            '“a lot”. The pause going on now is on the tinted line.',
      ),
      Text(
        'Example',
        style: unswitchText(12, weight: 600, color: palette.secondaryInk),
      ),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.gridline),
        ),
        child: const LevelView(example: _example),
      ),
      const SizedBox(height: 14),
      Text(
        'Click the gauge in the menu bar to see this at any time.',
        textAlign: TextAlign.center,
        style: unswitchText(14, color: palette.ink),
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
            ActionRow(
              key: const ValueKey('welcome-test'),
              label: switch (welcome.testSent) {
                null => 'Send a test warning (optional)',
                true => 'Test ready: send a prompt in any session',
                false => 'The test could not be prepared',
              },
              onTap: welcome.testSent == true
                  ? () {}
                  : ref.read(welcomeNotifierProvider.notifier).sendTest,
              last: true,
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
                primary(
                  'welcome-connect',
                  'Connect',
                  agents.busy ? null : notifier.connect,
                ),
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
