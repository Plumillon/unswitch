import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../formatters/dashboard_formatter.dart';
import '../notifiers/attention_notifier.dart';
import '../notifiers/today_notifier.dart';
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
    final load = attention.load;
    final waiting = format.waiting(attention.queue);
    final figures = format.today(today, attention.pace);
    final excluded = format.excluded(load);

    TextStyle ink(double size, {FontWeight? weight, Color? color}) => TextStyle(
      color: color ?? palette.ink,
      fontSize: size,
      fontWeight: weight,
    );

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _Card(
          palette: palette,
          children: [
            Row(
              children: [
                _LevelMark(
                  level: load != null && load.isMeaningful ? load.level : null,
                  palette: palette,
                ),
                const SizedBox(width: 10),
                Text(
                  format.headline(load),
                  style: ink(22, weight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              format.subtitle(load),
              style: ink(12, color: palette.secondaryInk),
            ),
            if (load != null && load.isMeaningful) ...[
              const SizedBox(height: 12),
              for (final row in format.signals(load))
                _SignalTile(row: row, palette: palette, format: format),
            ],
            if (excluded != null)
              Text(excluded, style: ink(11, color: palette.mutedInk)),
          ],
        ),
        const SizedBox(height: 16),
        Text('Ready when you are', style: ink(15, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        _Card(
          palette: palette,
          children: [
            if (waiting.isEmpty)
              Text(
                'Nothing needs you right now',
                style: ink(13, color: palette.secondaryInk),
              )
            else
              for (final row in waiting)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text(row.title, style: ink(13))),
                      Text(
                        row.detail,
                        style: ink(12, color: palette.secondaryInk),
                      ),
                    ],
                  ),
                ),
          ],
        ),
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

class _Card extends StatelessWidget {
  final UnswitchPalette palette;
  final List<Widget> children;

  const _Card({required this.palette, required this.children});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: palette.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: palette.gridline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

/// The same glyphs as the menu bar, in the level's colour.
class _LevelMark extends StatelessWidget {
  final LoadLevel? level;
  final UnswitchPalette palette;

  const _LevelMark({required this.level, required this.palette});

  @override
  Widget build(BuildContext context) => Text(
    level == LoadLevel.overloaded ? '◈' : '◯',
    style: TextStyle(
      fontSize: 22,
      color: level == null ? palette.mutedInk : palette.levels[level],
    ),
  );
}

class _SignalTile extends StatelessWidget {
  final SignalRow row;
  final UnswitchPalette palette;
  final DashboardFormatter format;

  const _SignalTile({
    required this.row,
    required this.palette,
    required this.format,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: palette.levels[row.level],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      row.title,
                      style: TextStyle(color: palette.ink, fontSize: 13),
                    ),
                  ),
                  Text(
                    row.value,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${format.levelName(row.level)} on its own\n${row.detail}',
                style: TextStyle(color: palette.mutedInk, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
