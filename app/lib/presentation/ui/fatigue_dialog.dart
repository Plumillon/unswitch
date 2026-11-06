import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../formatters/duration_formatter.dart';
import '../notifiers/fatigue_notifier.dart';
import 'palette.dart';

/// Records or corrects fatigue for today or a day the person forgot: one
/// row per day, one click per score.
class FatigueDialog extends ConsumerWidget {
  const FatigueDialog({super.key});

  static Future<void> show(BuildContext context) =>
      showDialog<void>(context: context, builder: (_) => const FatigueDialog());

  String _label(DateTime day, int index) => switch (index) {
    0 => 'Today',
    1 => 'Yesterday',
    _ => const DurationFormatter().day(day),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = UnswitchPalette.of(context);
    final days = ref.watch(fatigueNotifierProvider);
    final notifier = ref.read(fatigueNotifierProvider.notifier);

    return AlertDialog(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'How tired did you feel?',
        style: unswitchText(20, weight: 800, color: palette.ink),
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '1 fresh, 5 exhausted. Pick again to change a day.',
              style: unswitchText(13, color: palette.secondaryInk),
            ),
            const SizedBox(height: 8),
            for (final (index, (day, score)) in days.indexed)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: index == days.length - 1
                      ? null
                      : Border(bottom: BorderSide(color: palette.gridline)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _label(day, index),
                        style: unswitchText(
                          15,
                          weight: index == 0 ? 600 : 400,
                          color: palette.ink,
                        ),
                      ),
                    ),
                    for (
                      var value = FatigueEntryEntity.minScore;
                      value <= FatigueEntryEntity.maxScore;
                      value++
                    )
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: OutlinedButton(
                            key: ValueKey('fatigue-$index-$value'),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              side: BorderSide(
                                color: value == score
                                    ? palette.accent
                                    : palette.secondaryInk,
                              ),
                              backgroundColor: value == score
                                  ? palette.accent
                                  : null,
                            ),
                            onPressed: () => notifier.record(day, value),
                            child: Text(
                              '$value',
                              style: unswitchText(
                                15,
                                weight: 700,
                                color: value == score
                                    ? palette.onAccent
                                    : palette.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
