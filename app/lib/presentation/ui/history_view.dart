import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../formatters/duration_formatter.dart';
import '../notifiers/history_notifier.dart';
import 'load_chart.dart';
import 'palette.dart';

/// How much time was spent overloaded: three figures, a chart, a table.
class HistoryView extends ConsumerStatefulWidget {
  const HistoryView({super.key});

  @override
  ConsumerState<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends ConsumerState<HistoryView> {
  bool _table = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(historyNotifierProvider);
    final notifier = ref.read(historyNotifierProvider.notifier);
    final palette = UnswitchPalette.of(context);
    const format = DurationFormatter();
    final history = state.history;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 days')),
                ButtonSegment(value: 30, label: Text('30 days')),
              ],
              selected: {state.days},
              onSelectionChanged: (s) => notifier.showDays(s.single),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Refresh',
              onPressed: notifier.refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (history == null)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (history.activeTime == Duration.zero)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              'Nothing yet: the load is counted once you have been active for '
              'a while.',
              style: TextStyle(color: palette.secondaryInk),
            ),
          )
        else ...[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Figure(
                value: format.duration(history.timeAt(LoadLevel.overloaded)),
                label: 'Overloaded',
                palette: palette,
              ),
              _Figure(
                value: format.share(history.shareAt(LoadLevel.overloaded)),
                label: 'of ${format.duration(history.activeTime)} active',
                palette: palette,
              ),
              _Figure(
                value: format.duration(history.longestOverloaded),
                label: 'Longest overloaded stretch',
                palette: palette,
              ),
            ],
          ),
          const SizedBox(height: 24),
          LoadChart(history: history),
          const SizedBox(height: 12),
          _Legend(palette: palette),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _table = !_table),
              child: Text(_table ? 'Hide table' : 'Show as table'),
            ),
          ),
          if (_table) _HistoryTable(history: history, palette: palette),
          const SizedBox(height: 16),
          Text(
            'Replayed from your recorded events with your current rules, every '
            '5 minutes while you were active. The rules are informed by '
            'studies, not validated limits: see Settings.',
            style: TextStyle(color: palette.mutedInk, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  final String value;
  final String label;
  final UnswitchPalette palette;

  const _Figure({
    required this.value,
    required this.label,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) => Container(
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
          value,
          style: TextStyle(
            color: palette.ink,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(color: palette.secondaryInk, fontSize: 12),
        ),
      ],
    ),
  );
}

class _Legend extends StatelessWidget {
  final UnswitchPalette palette;

  const _Legend({required this.palette});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 16,
    children: [
      for (final level in LoadChart.order.reversed)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: palette.levels[level],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              loadLevelName(level),
              style: TextStyle(color: palette.secondaryInk, fontSize: 12),
            ),
          ],
        ),
    ],
  );
}

class _HistoryTable extends StatelessWidget {
  final LoadHistoryEntity history;
  final UnswitchPalette palette;

  const _HistoryTable({required this.history, required this.palette});

  @override
  Widget build(BuildContext context) {
    const format = DurationFormatter();
    final style = TextStyle(
      color: palette.ink,
      fontSize: 12,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return DataTable(
      headingTextStyle: style.copyWith(color: palette.secondaryInk),
      dataTextStyle: style,
      columnSpacing: 16,
      columns: const [
        DataColumn(label: Text('Day')),
        DataColumn(label: Text('Active'), numeric: true),
        DataColumn(label: Text('Stretched'), numeric: true),
        DataColumn(label: Text('Overloaded'), numeric: true),
        DataColumn(label: Text('Longest'), numeric: true),
      ],
      rows: [
        for (final day in history.days.reversed)
          DataRow(
            cells: [
              DataCell(Text(format.day(day.day))),
              DataCell(Text(format.duration(day.activeTime))),
              DataCell(Text(format.duration(day.timeAt(LoadLevel.stretched)))),
              DataCell(Text(format.duration(day.timeAt(LoadLevel.overloaded)))),
              DataCell(Text(format.duration(day.longestOverloaded))),
            ],
          ),
      ],
    );
  }
}
