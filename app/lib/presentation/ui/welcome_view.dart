import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:unswitch_core/unswitch_core.dart';

import '../notifiers/agents_notifier.dart';
import '../notifiers/settings_notifier.dart';
import '../notifiers/states/welcome_state.dart';
import '../notifiers/welcome_notifier.dart';
import 'load_card.dart';
import 'palette.dart';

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
          padding: const EdgeInsets.only(top: 20),
          child: _StepDots(step: step, palette: palette),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
            children: switch (step) {
              WelcomeStep.welcome => _welcome(palette),
              WelcomeStep.connect => _connect(ref, palette),
              WelcomeStep.notifications => _notifications(welcome, palette),
              WelcomeStep.howToRead => [_HowToRead(palette: palette)],
              WelcomeStep.ready => _ready(ref, welcome, palette),
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 28, 20),
          child: Row(
            children: [
              if (step == WelcomeStep.welcome)
                TextButton(
                  key: const ValueKey('welcome-skip'),
                  onPressed: notifier.finish,
                  child: const Text('Skip'),
                )
              else
                TextButton(
                  key: const ValueKey('welcome-back'),
                  onPressed: notifier.back,
                  child: const Text('Back'),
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

  Text _title(String text, UnswitchPalette palette) => Text(
    text,
    style: TextStyle(
      color: palette.ink,
      fontSize: 24,
      fontWeight: FontWeight.w600,
    ),
  );

  TextStyle _secondary(UnswitchPalette palette) =>
      TextStyle(color: palette.secondaryInk, fontSize: 13);

  List<Widget> _welcome(UnswitchPalette palette) => [
    _title('Welcome to Unswitch', palette),
    const SizedBox(height: 8),
    Text(
      'It tells you, calmly, when you switch between agents faster than you '
      'can settle into a task.',
      style: _secondary(palette),
    ),
    const SizedBox(height: 16),
    Text(
      'Your prompts never leave this Mac and are never stored. Unswitch only '
      'notes who sent each one: you or an agent.',
      style: _secondary(palette),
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
    return [
      _title('Connect your agents', palette),
      const SizedBox(height: 8),
      Text(
        agents.ingestCommand == null
            ? 'This copy of Unswitch has no command-line tool to connect '
                  'with. Install the app from its disk image.'
            : 'Unswitch adds a small hook to each agent, so it knows when you '
                  'send a prompt.',
        style: _secondary(palette),
      ),
      const SizedBox(height: 16),
      for (final c in agents.connections)
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(c.agent),
          trailing: Text(
            c.connected ? 'Connected' : 'Found',
            style: _secondary(palette),
          ),
        ),
      if (setUp) ...[
        const SizedBox(height: 8),
        Text(
          agents.connections.isEmpty
              ? 'No agent found on this Mac yet: Claude Code, Codex and '
                    'Cursor are supported. Connect later in Settings.'
              : 'Connected ${connected.length} of '
                    '${agents.connections.length} configurations. Open '
                    'sessions pick this up by themselves.',
          style: _secondary(palette),
        ),
        for (final step in nextSteps)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              step,
              style: TextStyle(
                color: palette.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    ];
  }

  List<Widget> _notifications(WelcomeState welcome, UnswitchPalette palette) =>
      [
        _title('Allow notifications', palette),
        const SizedBox(height: 8),
        Text(
          'When you are overloaded, Unswitch tells you as you send your next '
          'prompt. A notification makes sure you see it. At most once an hour.',
          style: _secondary(palette),
        ),
        if (welcome.notificationsAllowed == false)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Notifications are off: turn them on in System Settings, '
              'Notifications, Unswitch.',
              style: TextStyle(
                color: palette.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ];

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
      const SizedBox(height: 8),
      Text(
        'Unswitch starts saying something after $minutes minutes of work.',
        style: _secondary(palette),
      ),
      const SizedBox(height: 12),
      SwitchListTile(
        key: const ValueKey('welcome-fatigue'),
        contentPadding: EdgeInsets.zero,
        title: const Text('Ask how tired I feel'),
        subtitle: const Text('Once a day, from 17:00'),
        value: settings.load?.fatigueCheckIn ?? true,
        onChanged: settings.load == null
            ? null
            : (on) => settingsNotifier.setFatigueCheckIn(on),
      ),
      if (settings.launchAtLogin != null)
        SwitchListTile(
          key: const ValueKey('welcome-login'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Open at login'),
          value: settings.launchAtLogin!,
          onChanged: (_) => settingsNotifier.toggleLaunchAtLogin(),
        ),
      if (connected)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const ValueKey('welcome-test'),
            onPressed: welcome.testSent == true
                ? null
                : ref.read(welcomeNotifierProvider.notifier).sendTest,
            child: Text(switch (welcome.testSent) {
              null => 'Send a test warning (optional)',
              true => 'Test ready: send a prompt in any session',
              false => 'The test could not be prepared',
            }),
          ),
        ),
    ];
  }

  /// The step's main button, on the right.
  List<Widget> _actions(WidgetRef ref, WelcomeState welcome) {
    final notifier = ref.read(welcomeNotifierProvider.notifier);
    final agents = ref.watch(agentsNotifierProvider);
    FilledButton primary(String key, String label, VoidCallback? onPressed) =>
        FilledButton(
          key: ValueKey(key),
          onPressed: onPressed,
          child: Text(label),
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
                TextButton(
                  key: const ValueKey('welcome-not-now'),
                  onPressed: notifier.next,
                  child: const Text('Not now'),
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
              color: s == step ? palette.ink : palette.gridline,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    ),
  );
}

/// The onboarding's explanation: an example card and what to look at.
class _HowToRead extends StatelessWidget {
  final UnswitchPalette palette;

  const _HowToRead({required this.palette});

  /// A stretched hour: switching faster than a task takes to resume.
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
  );

  static const List<String> _notes = [
    'Your level, what it means, and the one thing to do. Steady needs '
        'nothing from you.',
    'Each line is one signal. The dot is you; the marks are the '
        'thresholds, which you can change in Settings.',
    'Hover a level name for its meaning; click a signal for why it '
        'matters, with its study.',
    'Click the menu-bar glyph to see this at any time. Right-click it for '
        'the menu.',
  ];

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('welcome-how-to-read'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'How to read it',
        style: TextStyle(
          color: palette.ink,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 10),
      for (final (i, note) in _notes.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.levels[LoadLevel.stretched],
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    color: palette.surface,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  note,
                  style: TextStyle(color: palette.ink, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 8),
      Text('Example', style: TextStyle(color: palette.mutedInk, fontSize: 11)),
      const SizedBox(height: 4),
      const LoadCard(example: _example),
    ],
  );
}
