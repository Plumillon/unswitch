import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifiers/feedback_notifier.dart';
import 'palette.dart';
import 'settings_view.dart';

/// Feedback for the developer: the person writes, Unswitch makes a file,
/// the person sends it however they like.
class FeedbackView extends ConsumerStatefulWidget {
  const FeedbackView({super.key});

  @override
  ConsumerState<FeedbackView> createState() => _FeedbackViewState();
}

class _FeedbackViewState extends ConsumerState<FeedbackView> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    final state = ref.watch(feedbackNotifierProvider);
    final notifier = ref.read(feedbackNotifierProvider.notifier);
    final secondary = unswitchText(
      14,
      height: 1.5,
      color: palette.secondaryInk,
    );
    final saved = state.savedPath;

    return ListView(
      padding: const EdgeInsets.fromLTRB(36, 24, 36, 28),
      children: [
        Text(
          'Unswitch makes a file. You send it to whoever gave you the app.',
          style: secondary,
        ),
        const SizedBox(height: 4),
        Text(
          'It holds your words, versions, connected agents and figures: '
          'never a prompt or a message.',
          style: secondary,
        ),
        const SizedBox(height: 14),
        TextField(
          key: const ValueKey('feedback-text'),
          controller: _text,
          minLines: 6,
          maxLines: 12,
          style: unswitchText(15, color: palette.ink),
          decoration: InputDecoration(
            hintText: 'What happened? What would you like?',
            filled: true,
            fillColor: palette.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        SettingsCard(
          children: [
            SwitchRow(
              key: const ValueKey('feedback-noting'),
              label: 'Note how my agents report prompts',
              note:
                  'Times and labels only, never your prompts. Use your agents '
                  'a few minutes first; turning it off deletes what was noted.',
              value: state.noting ?? false,
              onChanged: state.noting == null || state.busy
                  ? null
                  : notifier.setNoting,
              last: true,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            key: const ValueKey('feedback-create'),
            onPressed: state.busy
                ? null
                : () => notifier.createReport(_text.text),
            child: Text(state.busy ? 'Creating…' : 'Create report file'),
          ),
        ),
        if (saved != null) ...[
          const SizedBox(height: 12),
          Text(
            'Saved on your Desktop, and shown in Finder: '
            '${saved.split('/').last}. Send it by email, message or AirDrop.',
            style: secondary,
          ),
        ],
        if (state.failed) ...[
          const SizedBox(height: 12),
          Text('The report could not be created.', style: secondary),
        ],
      ],
    );
  }
}
