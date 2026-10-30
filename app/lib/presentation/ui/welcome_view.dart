import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifiers/agents_notifier.dart';
import '../notifiers/welcome_notifier.dart';
import 'palette.dart';

/// First launch: one click sets everything up. The test is optional.
class WelcomeView extends ConsumerWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = UnswitchPalette.of(context);
    final welcome = ref.watch(welcomeNotifierProvider);
    final notifier = ref.read(welcomeNotifierProvider.notifier);
    final agents = ref.watch(agentsNotifierProvider);
    final connected = agents.connections.where((c) => c.connected).toList();
    final setUp = welcome.notificationsAllowed != null;
    final nextSteps = {
      for (final c in connected)
        if (c.nextStep != null) '${c.nextStep}.',
    };
    final secondary = TextStyle(color: palette.secondaryInk, fontSize: 13);

    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
      children: [
        Text(
          'Welcome to Unswitch',
          style: TextStyle(
            color: palette.ink,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Unswitch notices when you switch between agents faster than you '
          'can get back into a task, and tells you, calmly. Nothing leaves '
          'this Mac, and it never reads your prompts.',
          style: secondary,
        ),
        const SizedBox(height: 24),
        if (agents.ingestCommand == null)
          Text(
            'This copy of Unswitch has no command-line tool to connect '
            'with. Install the app from its disk image.',
            style: secondary,
          )
        else if (!setUp)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              key: const ValueKey('welcome-set-up'),
              onPressed: agents.busy ? null : notifier.setUp,
              child: const Text('Set up'),
            ),
          )
        else ...[
          Text(
            agents.connections.isEmpty
                ? 'No agent found on this Mac yet: Claude Code, Codex and '
                      'Cursor are supported. Connect later in Settings.'
                : 'Connected ${connected.length} of '
                      '${agents.connections.length} configurations. Open '
                      'sessions pick this up by themselves.',
            style: secondary,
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
          if (welcome.notificationsAllowed == false)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Notifications are off: turn them on in System Settings, '
                'Notifications, Unswitch.',
                style: secondary,
              ),
            ),
        ],
        if (agents.ingestCommand != null && !setUp)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Connects every agent it finds and asks to send notifications.',
              style: TextStyle(color: palette.mutedInk, fontSize: 11),
            ),
          ),
        const SizedBox(height: 24),
        if (connected.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const ValueKey('welcome-test'),
              onPressed: welcome.testSent == true ? null : notifier.sendTest,
              child: Text(switch (welcome.testSent) {
                null => 'Send a test warning (optional)',
                true => 'Test ready: send a prompt in any session',
                false => 'The test could not be prepared',
              }),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const ValueKey('welcome-done'),
            onPressed: notifier.finish,
            child: Text(setUp ? 'Done' : 'Skip'),
          ),
        ),
      ],
    );
  }
}
