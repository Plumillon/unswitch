import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifiers/agents_notifier.dart';
import 'palette.dart';

/// Which agent configurations report to Unswitch, and one click to connect
/// them all. Found automatically; any other folder can be added by hand.
class AgentsSection extends ConsumerStatefulWidget {
  const AgentsSection({super.key});

  @override
  ConsumerState<AgentsSection> createState() => _AgentsSectionState();
}

class _AgentsSectionState extends ConsumerState<AgentsSection> {
  final TextEditingController _folder = TextEditingController();

  @override
  void dispose() {
    _folder.dispose();
    super.dispose();
  }

  String _short(String path) {
    const home = '/Users/';
    if (!path.startsWith(home)) return path;
    final rest = path.substring(home.length);
    final slash = rest.indexOf('/');
    return slash < 0 ? path : '~${rest.substring(slash)}';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(agentsNotifierProvider);
    final notifier = ref.read(agentsNotifierProvider.notifier);
    final palette = UnswitchPalette.of(context);
    final secondary = TextStyle(color: palette.secondaryInk, fontSize: 12);
    final connected = state.connections.where((c) => c.connected).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your agents',
          style: TextStyle(
            color: palette.ink,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          state.connections.isEmpty
              ? 'No agent configuration found on this Mac yet.'
              : '$connected of ${state.connections.length} configurations connected. '
                    'Open sessions pick this up by themselves: no restart needed.',
          style: secondary,
        ),
        const SizedBox(height: 8),
        for (final connection in state.connections)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Icon(
                  connection.connected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 16,
                  color: connection.connected
                      ? palette.levels.values.elementAt(1)
                      : palette.mutedInk,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${connection.agent}  ${_short(connection.location)}'
                    '${connection.ingestCommand == null ? '' : '\n    calls ${_short(connection.ingestCommand!)}'}'
                    '${connection.nextStep == null ? '' : '\n    then: ${connection.nextStep}'}',
                    style: TextStyle(color: palette.ink, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        if (state.ingestCommand == null)
          Text(
            'This copy of Unswitch has no command-line tool to connect with. '
            'Install the app from its disk image, or run make install.',
            style: secondary,
          )
        else
          Wrap(
            spacing: 12,
            children: [
              FilledButton(
                onPressed: state.busy ? null : notifier.connectAll,
                child: const Text('Connect all'),
              ),
              TextButton(
                onPressed: state.busy || connected == 0
                    ? null
                    : notifier.disconnectAll,
                child: const Text('Disconnect all'),
              ),
            ],
          ),
        const SizedBox(height: 12),
        Text(
          'Unswitch finds the default configuration of each agent and the '
          'profiles of known launchers (Orca). Another tool keeps its own '
          'folder? Add it here:',
          style: TextStyle(color: palette.mutedInk, fontSize: 11),
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _folder,
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: '/path/to/configuration/folder',
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: state.busy || state.ingestCommand == null
                  ? null
                  : () {
                      notifier.addFolder(_folder.text);
                      _folder.clear();
                    },
              child: const Text('Add'),
            ),
          ],
        ),
      ],
    );
  }
}
