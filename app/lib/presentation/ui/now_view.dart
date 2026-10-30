import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../formatters/dashboard_formatter.dart';
import '../formatters/load_guide_formatter.dart';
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
    const guide = LoadGuideFormatter();
    final load = attention.load;
    final action = load == null ? null : guide.action(load);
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
              const SizedBox(height: 6),
              Text(guide.meaning(load.level, load.settings), style: ink(13)),
              if (action != null) ...[
                const SizedBox(height: 10),
                Container(
                  key: const ValueKey('load-action'),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: palette.page,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: palette.levels[load.level]!),
                  ),
                  child: Text(action, style: ink(13, weight: FontWeight.w600)),
                ),
              ],
              const SizedBox(height: 14),
              _Legend(palette: palette, format: format),
              const SizedBox(height: 4),
              for (final row in format.signals(load))
                _SignalTile(row: row, palette: palette, format: format),
            ],
            if (excluded != null)
              Text(excluded, style: ink(11, color: palette.mutedInk)),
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

/// What the scales' colours stand for, once for all of them.
class _Legend extends StatelessWidget {
  final UnswitchPalette palette;
  final DashboardFormatter format;

  const _Legend({required this.palette, required this.format});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 14,
    children: [
      for (final level in LoadLevel.values)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 6,
              decoration: BoxDecoration(
                color: palette.levels[level],
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 5),
            Text(
              format.levelName(level),
              style: TextStyle(color: palette.secondaryInk, fontSize: 11),
            ),
          ],
        ),
      Text(
        '● you',
        style: TextStyle(color: palette.secondaryInk, fontSize: 11),
      ),
    ],
  );
}

/// A signal at a glance: coloured zones, threshold marks, and a dot where
/// the person is now.
class ScaleBar extends StatelessWidget {
  final SignalScale scale;
  final UnswitchPalette palette;

  const ScaleBar({super.key, required this.scale, required this.palette});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      double x(double value) => (value / scale.max).clamp(0, 1) * width;
      final value = scale.value;
      return SizedBox(
        height: 30,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final zone in scale.zones)
              Positioned(
                left: x(zone.from) + (zone.from == 0 ? 0 : 1),
                width: x(zone.to) - x(zone.from) - (zone.from == 0 ? 1 : 2),
                top: 5,
                height: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.levels[zone.level],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            for (final tick in scale.ticks)
              Positioned(
                left: x(tick.at) - 20,
                width: 40,
                top: 14,
                child: Text(
                  tick.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.mutedInk, fontSize: 10),
                ),
              ),
            if (value != null)
              Positioned(
                key: const ValueKey('scale-dot'),
                left: x(value) - 8,
                top: 0,
                width: 16,
                height: 16,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.ink,
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.surface, width: 3),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _SignalTile extends StatefulWidget {
  final SignalRow row;
  final UnswitchPalette palette;
  final DashboardFormatter format;

  const _SignalTile({
    required this.row,
    required this.palette,
    required this.format,
  });

  @override
  State<_SignalTile> createState() => _SignalTileState();
}

class _SignalTileState extends State<_SignalTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final palette = widget.palette;
    final small = TextStyle(color: palette.secondaryInk, fontSize: 12);
    return InkWell(
      key: ValueKey('why-${row.signal.name}'),
      borderRadius: BorderRadius.circular(6),
      onTap: () => setState(() => _open = !_open),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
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
                const SizedBox(width: 6),
                Icon(
                  _open ? Icons.expand_less : Icons.info_outline,
                  size: 15,
                  color: palette.mutedInk,
                ),
              ],
            ),
            const SizedBox(height: 6),
            ScaleBar(scale: row.scale, palette: palette),
            if (_open) ...[
              const SizedBox(height: 4),
              Text(
                [
                      '${widget.format.levelName(row.level)} on its own',
                      ...row.detail.split('\n'),
                    ]
                    .map((l) => '${l[0].toUpperCase()}${l.substring(1)}.')
                    .join(' '),
                style: small,
              ),
              const SizedBox(height: 4),
              Text(const LoadGuideFormatter().why(row.signal), style: small),
            ],
          ],
        ),
      ),
    );
  }
}
