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
    final selected = palette.levels[LoadLevel.stretched]!;

    return AlertDialog(
      title: const Text('How tired did you feel?'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '1 fresh, 5 exhausted. Click again to change a day.',
              style: TextStyle(color: palette.mutedInk, fontSize: 12),
            ),
            const SizedBox(height: 12),
            for (final (index, (day, score)) in days.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        _label(day, index),
                        style: TextStyle(color: palette.ink, fontSize: 13),
                      ),
                    ),
                    for (
                      var value = FatigueEntryEntity.minScore;
                      value <= FatigueEntryEntity.maxScore;
                      value++
                    )
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: SizedBox(
                          width: 40,
                          height: 32,
                          child: OutlinedButton(
                            key: ValueKey('fatigue-$index-$value'),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: value == score ? selected : null,
                              foregroundColor: value == score
                                  ? palette.surface
                                  : null,
                            ),
                            onPressed: () => notifier.record(day, value),
                            child: Text('$value'),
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
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
