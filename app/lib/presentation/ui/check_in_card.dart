import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../notifiers/check_in_notifier.dart';
import '../notifiers/settings_notifier.dart';
import '../notifiers/today_notifier.dart';
import 'palette.dart';

/// Once a day, at its end: how tired the person feels. One click, or not
/// now. Nothing shows the rest of the time.
class CheckInCard extends ConsumerWidget {
  /// The time now; tests pass a fixed one.
  final DateTime Function() now;

  const CheckInCard({super.key, this.now = DateTime.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayNotifierProvider);
    final enabled = ref.watch(
      settingsNotifierProvider.select((s) => s.load?.fatigueCheckIn ?? false),
    );
    ref.watch(checkInNotifierProvider);
    final checkIn = ref.read(checkInNotifierProvider.notifier);
    final now = this.now();
    if (!checkIn.isOffered(today, now, enabled: enabled)) {
      return const SizedBox.shrink();
    }

    final palette = UnswitchPalette.of(context);
    final muted = unswitchText(12, color: palette.secondaryInk);
    return Container(
      key: const ValueKey('check-in'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      decoration: BoxDecoration(
        color: palette.tint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How tired do you feel right now?',
            style: unswitchText(15, weight: 700, color: palette.ink),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (
                var score = FatigueEntryEntity.minScore;
                score <= FatigueEntryEntity.maxScore;
                score++
              ) ...[
                if (score != FatigueEntryEntity.minScore)
                  const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      key: ValueKey('check-in-$score'),
                      onPressed: () => checkIn.record(score),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        foregroundColor: palette.ink,
                        side: BorderSide(color: palette.secondaryInk),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        '$score',
                        style: unswitchText(
                          15,
                          weight: 700,
                          color: palette.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text('fresh', style: muted),
              const Spacer(),
              Text('exhausted', style: muted),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text('Only you see it, on this Mac.', style: muted),
              ),
              TextButton(
                key: const ValueKey('check-in-not-now'),
                onPressed: () => checkIn.notNow(now),
                child: Text(
                  'Not now',
                  style: unswitchText(13, weight: 600, color: palette.ink),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
