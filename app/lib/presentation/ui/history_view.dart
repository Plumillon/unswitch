import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../formatters/duration_formatter.dart';
import '../formatters/level_formatter.dart';
import '../notifiers/app_tab_notifier.dart';
import '../notifiers/fatigue_notifier.dart';
import '../notifiers/history_notifier.dart';
import 'app_shell.dart';
import 'fatigue_dialog.dart';
import 'fitted_page.dart';
import 'palette.dart';

/// Looking back: time overloaded, and each day split into calm, busy and
/// overloaded, with how tired the person felt.
class HistoryView extends ConsumerStatefulWidget {
  const HistoryView({super.key});

  @override
  ConsumerState<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends ConsumerState<HistoryView> {
  bool _table = false;

  void _recordFatigue() {
    ref.read(fatigueNotifierProvider.notifier).load();
    FatigueDialog.show(context);
  }

  @override
  Widget build(BuildContext context) {
    // "Record fatigue…" from the panel opens the dialog here, once.
    if (ref.watch(fatigueRequestNotifierProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(fatigueRequestNotifierProvider.notifier).done();
        if (mounted) _recordFatigue();
      });
    }
    final state = ref.watch(historyNotifierProvider);
    final notifier = ref.read(historyNotifierProvider.notifier);
    final palette = UnswitchPalette.of(context);
    const format = DurationFormatter();
    final history = state.history;

    return FittedPage(
      padding: const EdgeInsets.fromLTRB(36, 20, 36, 24),
      children: [
        Row(
          children: [
            Segmented<int>(
              key: const ValueKey('history-range'),
              value: state.days,
              options: const [(7, '7 days'), (30, '30 days')],
              onChanged: notifier.showDays,
            ),
            const Spacer(),
            if (history != null && history.activeTime > Duration.zero)
              TextButton(
                key: const ValueKey('history-table'),
                onPressed: () => setState(() => _table = !_table),
                child: Text(
                  _table ? 'Show as bars' : 'Show as table',
                  style: unswitchText(13, color: palette.secondaryInk),
                ),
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
              'Nothing yet: each day shows here once you have worked with '
              'your agents for a while.',
              style: unswitchText(14, color: palette.secondaryInk),
            ),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: _Stat(
                  value: format.duration(history.timeAt(LoadLevel.overloaded)),
                  label: state.days == 7
                      ? 'overloaded this week'
                      : 'overloaded in 30 days',
                  palette: palette,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stat(
                  value: format.duration(history.longestOverloaded),
                  label: _longestLabel(history, format),
                  palette: palette,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Card(
            palette: palette,
            child: _table
                ? _Table(
                    history: history,
                    fatigue: state.fatigue,
                    palette: palette,
                  )
                : _Bars(
                    history: history,
                    fatigue: state.fatigue,
                    week: state.days == 7,
                    palette: palette,
                  ),
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const ValueKey('history-fatigue'),
            onPressed: _recordFatigue,
            child: Text(
              'Record fatigue for a day…',
              style: unswitchText(14, weight: 600, color: palette.ink),
            ),
          ),
        ),
      ],
    );
  }

  String _longestLabel(LoadHistoryEntity history, DurationFormatter format) {
    final longest = history.longestOverloaded;
    if (longest == Duration.zero) return 'longest overloaded stretch';
    final day = history.days.lastWhere((d) => d.longestOverloaded == longest);
    return 'longest overloaded stretch, ${format.day(day.day)}';
  }
}

class _Card extends StatelessWidget {
  final UnswitchPalette palette;
  final Widget child;

  const _Card({required this.palette, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    decoration: BoxDecoration(
      color: palette.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: palette.gridline),
    ),
    child: child,
  );
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  final UnswitchPalette palette;

  const _Stat({
    required this.value,
    required this.label,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) => _Card(
    palette: palette,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: unswitchText(
            28,
            weight: 800,
            height: 1.15,
            color: palette.ink,
          ),
        ),
        Text(label, style: unswitchText(13, color: palette.secondaryInk)),
      ],
    ),
  );
}

/// One bar per day, newest last: calm, busy and overloaded time, side by
/// side, scaled to the busiest day; fatigue as 1 to 5 dots.
class _Bars extends StatelessWidget {
  final LoadHistoryEntity history;
  final Map<DateTime, int> fatigue;
  final bool week;
  final UnswitchPalette palette;

  const _Bars({
    required this.history,
    required this.fatigue,
    required this.week,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    const format = DurationFormatter();
    const levels = LevelFormatter();
    final longestDay = history.days.fold(
      Duration.zero,
      (longest, day) => day.activeTime > longest ? day.activeTime : longest,
    );
    final muted = unswitchText(12, color: palette.secondaryInk);
    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 64),
            Expanded(child: Text('Active time', style: muted)),
            SizedBox(width: 72, child: Text('Fatigue', style: muted)),
          ],
        ),
        const SizedBox(height: 6),
        for (final day in history.days)
          SizedBox(
            height: 30,
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    week
                        ? format.axisDay(day.day, week: true)
                        : '${format.axisDay(day.day, week: true)} '
                              '${day.day.day}',
                    style: unswitchText(13, weight: 600, color: palette.ink),
                  ),
                ),
                Expanded(
                  child: day.activeTime == Duration.zero
                      ? Text('no activity', style: muted)
                      : Tooltip(
                          message: [
                            format.day(day.day),
                            for (final level in LoadLevel.values)
                              '${levels.levelName(level)}: '
                                  '${format.duration(day.timeAt(level))}',
                          ].join('\n'),
                          child: _DayBar(
                            day: day,
                            longest: longestDay,
                            palette: palette,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 60,
                  child: _FatigueDots(
                    score: fatigue[day.day],
                    palette: palette,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          children: [
            for (final level in LoadLevel.values)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: palette.levels[level],
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(levels.levelName(level), style: muted),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _DayBar extends StatelessWidget {
  final DailyLoadEntity day;
  final Duration longest;
  final UnswitchPalette palette;

  const _DayBar({
    required this.day,
    required this.longest,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final perSecond = constraints.maxWidth / longest.inSeconds;
      return Row(
        children: [
          for (final level in LoadLevel.values)
            if (day.timeAt(level) > Duration.zero)
              Container(
                width: (day.timeAt(level).inSeconds * perSecond - 2).clamp(
                  1.0,
                  constraints.maxWidth,
                ),
                height: 14,
                // 2 px of surface between the parts.
                margin: const EdgeInsets.only(right: 2),
                decoration: BoxDecoration(
                  color: palette.levels[level],
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
        ],
      );
    },
  );
}

class _FatigueDots extends StatelessWidget {
  final int? score;
  final UnswitchPalette palette;

  const _FatigueDots({required this.score, required this.palette});

  @override
  Widget build(BuildContext context) {
    final score = this.score;
    if (score == null) {
      return Text(
        'no entry',
        style: unswitchText(12, color: palette.secondaryInk),
      );
    }
    return Semantics(
      label: 'Fatigue $score of 5',
      child: Row(
        children: [
          for (var i = 1; i <= 5; i++)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i <= score ? palette.ink : null,
                border: Border.all(color: palette.secondaryInk),
              ),
            ),
        ],
      ),
    );
  }
}

class _Table extends StatelessWidget {
  final LoadHistoryEntity history;
  final Map<DateTime, int> fatigue;
  final UnswitchPalette palette;

  const _Table({
    required this.history,
    required this.fatigue,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    const format = DurationFormatter();
    const levels = LevelFormatter();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 18,
        headingTextStyle: unswitchText(
          12,
          weight: 600,
          color: palette.secondaryInk,
        ),
        dataTextStyle: unswitchText(13, color: palette.ink),
        columns: [
          const DataColumn(label: Text('Day')),
          for (final level in LoadLevel.values)
            DataColumn(label: Text(levels.levelName(level)), numeric: true),
          const DataColumn(label: Text('Longest'), numeric: true),
          const DataColumn(label: Text('Fatigue'), numeric: true),
        ],
        rows: [
          for (final day in history.days.reversed)
            DataRow(
              cells: [
                DataCell(Text(format.day(day.day))),
                for (final level in LoadLevel.values)
                  DataCell(Text(format.duration(day.timeAt(level)))),
                DataCell(Text(format.duration(day.longestOverloaded))),
                DataCell(
                  Text(
                    fatigue[day.day] == null ? '-' : '${fatigue[day.day]}/5',
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
