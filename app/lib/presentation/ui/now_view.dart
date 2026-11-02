import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../formatters/dashboard_formatter.dart';
import '../notifiers/attention_notifier.dart';
import '../notifiers/today_notifier.dart';
import 'check_in_card.dart';
import 'load_card.dart';
import 'palette.dart';

/// The menu's figures, live, with their thresholds and sources.
class NowView extends ConsumerWidget {
  const NowView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attention = ref.watch(attentionNotifierProvider);
    final today = ref.watch(todayNotifierProvider);
    final palette = UnswitchPalette.of(context);
    const format = DashboardFormatter();
    final figures = format.today(today, attention.pace);

    TextStyle ink(double size, {FontWeight? weight, Color? color}) => TextStyle(
      color: color ?? palette.ink,
      fontSize: size,
      fontWeight: weight,
    );

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const CheckInCard(),
        const LoadCard(),
        const SizedBox(height: 16),
        Text('Today', style: ink(15, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (figures.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final figure in figures)
                Container(
                  width: 146,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: palette.gridline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        figure.value,
                        style: ink(20, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        figure.label,
                        style: ink(12, color: palette.secondaryInk),
                      ),
                      if (figure.note != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          figure.note!,
                          style: ink(11, color: palette.mutedInk),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
