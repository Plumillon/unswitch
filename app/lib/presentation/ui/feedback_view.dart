import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifiers/feedback_notifier.dart';
import 'palette.dart';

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
    final secondary = TextStyle(color: palette.secondaryInk, fontSize: 12);
    final saved = state.savedPath;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Send feedback',
          style: TextStyle(
            color: palette.ink,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Write what happened or what you would like, then create a report '
          'file and send it to the developer however you like. It holds your '
          'words, versions, connected agents and figures: never a prompt or a '
          'message.',
          style: secondary,
        ),
        const SizedBox(height: 14),
        TextField(
          key: const ValueKey('feedback-text'),
          controller: _text,
          minLines: 4,
          maxLines: 10,
          decoration: const InputDecoration(
            hintText: 'What happened? What would you like?',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          key: const ValueKey('feedback-noting'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Note how my agents report prompts'),
          subtitle: const Text(
            'Helps fix how prompts are counted. Times, IDs and labels only, '
            'no message text. Use your agents a few minutes before creating '
            'the report; turning it off deletes what was noted.',
          ),
          value: state.noting ?? false,
          onChanged: state.noting == null || state.busy
              ? null
              : notifier.setNoting,
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            key: const ValueKey('feedback-create'),
            onPressed: state.busy
                ? null
                : () => notifier.createReport(_text.text),
            child: Text(state.busy ? 'Creating…' : 'Create report file'),
          ),
        ),
        if (saved != null) ...[
          const SizedBox(height: 10),
          Text(
            'Saved on your Desktop, and shown in Finder: '
            '${saved.split('/').last}. Send it to the developer by email, '
            'message or AirDrop.',
            style: secondary,
          ),
        ],
        if (state.failed) ...[
          const SizedBox(height: 10),
          Text('The report could not be created.', style: secondary),
        ],
      ],
    );
  }
}
