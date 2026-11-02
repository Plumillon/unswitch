import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../formatters/dashboard_formatter.dart';
import '../formatters/load_guide_formatter.dart';
import '../notifiers/attention_notifier.dart';
import 'palette.dart';

/// The live level: what it means, the one thing to do, and each signal as a
/// scale, explained on click. In the Now tab and under the menu-bar glyph.
class LoadCard extends ConsumerWidget {
  /// Shown instead of the live load: the onboarding's example.
  final LoadEntity? example;

  const LoadCard({super.key, this.example});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attention = ref.watch(attentionNotifierProvider);
    final palette = UnswitchPalette.of(context);
    const format = DashboardFormatter();
    const guide = LoadGuideFormatter();
    final load = example ?? attention.load;
    final action = load == null ? null : guide.action(load);
    final excluded = format.excluded(load);

    TextStyle ink(double size, {FontWeight? weight, Color? color}) => TextStyle(
      color: color ?? palette.ink,
      fontSize: size,
      fontWeight: weight,
    );

    return _Card(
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: palette.page,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: palette.levels[load.level]!),
              ),
              child: Text(action, style: ink(13, weight: FontWeight.w600)),
            ),
          ],
          const SizedBox(height: 14),
          _Legend(palette: palette, format: format, rules: load.settings),
          const SizedBox(height: 4),
          for (final row in format.signals(load))
            _SignalTile(row: row, palette: palette, format: format),
          _PromptsRow(figure: format.prompts(load), palette: palette),
        ],
        if (excluded != null)
          Text(excluded, style: ink(11, color: palette.mutedInk)),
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

/// Prompts per hour: shown as is, without a scale or a level.
class _PromptsRow extends StatelessWidget {
  final ({String value, String detail}) figure;
  final UnswitchPalette palette;

  const _PromptsRow({required this.figure, required this.palette});

  @override
  Widget build(BuildContext context) => Padding(
    key: const ValueKey('load-prompts'),
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Prompts',
                style: TextStyle(color: palette.ink, fontSize: 13),
              ),
            ),
            Text(
              figure.value,
              style: TextStyle(
                color: palette.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            // Lines up with the signals' info icons.
            const SizedBox(width: 21),
          ],
        ),
        Text(
          figure.detail,
          style: TextStyle(color: palette.mutedInk, fontSize: 11),
        ),
      ],
    ),
  );
}

/// What the scales' colours stand for, once for all of them.
class _Legend extends StatelessWidget {
  final UnswitchPalette palette;
  final DashboardFormatter format;

  /// The person's thresholds, which the meanings quote.
  final LoadSettingsEntity rules;

  const _Legend({
    required this.palette,
    required this.format,
    required this.rules,
  });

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
            Tooltip(
              message:
                  '${format.levelName(level)}: '
                  '${const LoadGuideFormatter().meaning(level, rules)}',
              child: Text(
                format.levelName(level),
                style: TextStyle(
                  color: palette.secondaryInk,
                  fontSize: 11,
                  decoration: TextDecoration.underline,
                  decorationStyle: TextDecorationStyle.dotted,
                  decorationColor: palette.mutedInk,
                ),
              ),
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
            Text(
              row.definition,
              style: TextStyle(color: palette.mutedInk, fontSize: 11),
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
