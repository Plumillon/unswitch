import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifiers/agents_notifier.dart';
import '../notifiers/welcome_notifier.dart';
import 'palette.dart';

/// First launch: three steps, each one click, then the dashboard.
class WelcomeView extends ConsumerWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = UnswitchPalette.of(context);
    final welcome = ref.watch(welcomeNotifierProvider);
    final notifier = ref.read(welcomeNotifierProvider.notifier);
    final agents = ref.watch(agentsNotifierProvider);
    final connected = agents.connections.where((c) => c.connected).toList();
    final nextSteps = {
      for (final c in connected)
        if (c.nextStep != null) '${c.nextStep}.',
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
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
          style: TextStyle(color: palette.secondaryInk, fontSize: 13),
        ),
        const SizedBox(height: 24),
        _Step(
          number: 1,
          title: 'Connect your agents',
          palette: palette,
          done:
              connected.isNotEmpty &&
              connected.length == agents.connections.length,
          detail: agents.ingestCommand == null
              ? 'This copy of Unswitch has no command-line tool to connect '
                    'with. Install the app from its disk image.'
              : agents.connections.isEmpty
              ? 'No agent found on this Mac yet: Claude Code, Codex and '
                    'Cursor are supported. You can connect later in Settings.'
              : '${connected.length} of ${agents.connections.length} '
                    'configurations connected. Open sessions pick this up '
                    'by themselves.${nextSteps.isEmpty ? '' : '\n${nextSteps.join('\n')}'}',
          action: FilledButton(
            key: const ValueKey('welcome-connect'),
            onPressed:
                agents.busy ||
                    agents.ingestCommand == null ||
                    agents.connections.isEmpty
                ? null
                : ref.read(agentsNotifierProvider.notifier).connectAll,
            child: const Text('Connect all'),
          ),
        ),
        _Step(
          number: 2,
          title: 'Allow notifications',
          palette: palette,
          done: welcome.notificationsAllowed == true,
          detail: switch (welcome.notificationsAllowed) {
            null =>
              'So a warning cannot be missed, even in agents that cannot '
                  'show one in their chat.',
            true => 'Allowed.',
            false =>
              'Not allowed. You can change it in System Settings, '
                  'Notifications, Unswitch.',
          },
          action: FilledButton(
            key: const ValueKey('welcome-notifications'),
            onPressed: notifier.allowNotifications,
            child: const Text('Allow'),
          ),
        ),
        _Step(
          number: 3,
          title: 'See what a warning looks like',
          palette: palette,
          done: welcome.testSent == true,
          detail: switch (welcome.testSent) {
            null =>
              'Prepares a test: for 10 minutes, the next prompt you send in '
                  'each session shows it once.',
            true => 'Ready: send a prompt in any connected session.',
            false => 'The test could not be prepared.',
          },
          action: FilledButton(
            key: const ValueKey('welcome-test'),
            onPressed: connected.isEmpty ? null : notifier.sendTest,
            child: const Text('Send a test'),
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const ValueKey('welcome-done'),
            onPressed: notifier.finish,
            child: const Text('Done'),
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String title;
  final String detail;
  final bool done;
  final Widget action;
  final UnswitchPalette palette;

  const _Step({
    required this.number,
    required this.title,
    required this.detail,
    required this.done,
    required this.action,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: palette.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: palette.gridline),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          child: done
              ? Icon(
                  Icons.check_circle,
                  size: 20,
                  color: palette.levels.values.elementAt(1),
                )
              : Text(
                  '$number',
                  style: TextStyle(
                    color: palette.mutedInk,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                style: TextStyle(color: palette.secondaryInk, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (!done) action,
      ],
    ),
  );
}
