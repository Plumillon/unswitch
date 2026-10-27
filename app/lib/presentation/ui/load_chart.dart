import 'package:flutter/material.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../formatters/duration_formatter.dart';
import 'palette.dart';

/// One stacked bar per day: steady, stretched, overloaded, bottom to top, out
/// of the day's active time. Hover a bar for its numbers.
class LoadChart extends StatelessWidget {
  static const List<LoadLevel> order = [
    LoadLevel.steady,
    LoadLevel.stretched,
    LoadLevel.overloaded,
  ];
  static const double _height = 180;
  static const double _gap = 2;

  final LoadHistoryEntity history;

  const LoadChart({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    const format = DurationFormatter();
    final week = history.days.length <= 7;
    final longest = history.days.fold(
      Duration.zero,
      (max, d) => d.activeTime > max ? d.activeTime : max,
    );
    // Axis: at most 4 gridline steps, and a top that is a whole step above
    // the busiest day, so every bar sits inside a labelled scale.
    final busiestHours = (longest.inMinutes / 60).ceil().clamp(1, 24);
    final gridStep = busiestHours <= 4 ? 1 : (busiestHours / 4).ceil();
    final topHours = (busiestHours / gridStep).ceil() * gridStep;
    final top = Duration(hours: topHours);
    final labelStyle = TextStyle(color: palette.mutedInk, fontSize: 11);

    return Semantics(
      label: 'Active time per day, by load level. A table view is below.',
      child: SizedBox(
        height: _height + 32,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Y axis: hours, recessive.
            SizedBox(
              width: 28,
              height: _height + 24,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var h = 0; h <= topHours; h += gridStep)
                    Positioned(
                      right: 4,
                      bottom: 24 + _height * h / topHours - 7,
                      child: Text('${h}h', style: labelStyle),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  for (var h = 0; h <= topHours; h += gridStep)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 24 + _height * h / topHours,
                      child: Container(
                        height: 1,
                        color: h == 0 ? palette.baseline : palette.gridline,
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final day in history.days)
                        Expanded(
                          child: _DayBar(
                            day: day,
                            top: top,
                            height: _height,
                            gap: _gap,
                            palette: palette,
                            label: format.axisDay(day.day, week: week),
                            showLabel: week || day.day.day % 5 == 1,
                            labelStyle: labelStyle,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  final DailyLoadEntity day;
  final Duration top;
  final double height;
  final double gap;
  final UnswitchPalette palette;
  final String label;
  final bool showLabel;
  final TextStyle labelStyle;

  const _DayBar({
    required this.day,
    required this.top,
    required this.height,
    required this.gap,
    required this.palette,
    required this.label,
    required this.showLabel,
    required this.labelStyle,
  });

  @override
  Widget build(BuildContext context) {
    const format = DurationFormatter();
    final segments = [
      for (final level in LoadChart.order)
        if (day.timeAt(level) > Duration.zero) level,
    ];
    final tooltip = [
      format.day(day.day),
      if (day.activeTime == Duration.zero)
        'No activity'
      else ...[
        'Active ${format.duration(day.activeTime)}',
        for (final level in LoadChart.order.reversed)
          '${_name(level)}: ${format.duration(day.timeAt(level))}',
        if (day.longestOverloaded > Duration.zero)
          'Longest overloaded: ${format.duration(day.longestOverloaded)}',
      ],
    ].join('\n');

    return Tooltip(
      message: tooltip,
      waitDuration: Duration.zero,
      // The hit target is the whole column, wider and taller than the bar.
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              height: height,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (final level in segments.reversed)
                    Container(
                      height:
                          (height *
                                      day.timeAt(level).inSeconds /
                                      top.inSeconds -
                                  gap)
                              .clamp(1, height),
                      margin: EdgeInsets.only(top: gap),
                      decoration: BoxDecoration(
                        color: palette.levels[level],
                        // Rounded data end on the top segment only.
                        borderRadius: level == segments.last
                            ? const BorderRadius.vertical(
                                top: Radius.circular(4),
                              )
                            : BorderRadius.zero,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 24,
              child: Center(
                child: Text(showLabel ? label : '', style: labelStyle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _name(LoadLevel level) => switch (level) {
  LoadLevel.steady => 'Steady',
  LoadLevel.stretched => 'Stretched',
  LoadLevel.overloaded => 'Overloaded',
};

/// The level names, for the legend and the table.
String loadLevelName(LoadLevel level) => _name(level);
