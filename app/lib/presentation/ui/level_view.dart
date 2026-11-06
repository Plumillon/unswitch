import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../formatters/level_formatter.dart';
import '../notifiers/attention_notifier.dart';
import 'palette.dart';

/// The level at a glance: the gauge, its word, the one thing to do, and the
/// three figures that explain it. In the panel ([large] false) and the
/// window.
class LevelView extends ConsumerWidget {
  /// Shown instead of the live load: the walkthrough's example.
  final LoadEntity? example;
  final bool large;

  const LevelView({super.key, this.example, this.large = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = UnswitchPalette.of(context);
    final load = example ?? ref.watch(attentionNotifierProvider).load;
    final model = const LevelFormatter().format(load);
    if (model == null) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final early = model.state == LevelState.early;
    final long = model.word.length > 6;
    final wordSize = large ? (long ? 44.0 : 52.0) : (long ? 32.0 : 40.0);
    final figures = FigureList(
      figures: model.figures,
      palette: palette,
      numberSize: large ? 30 : 24,
    );

    return Column(
      key: ValueKey('level-${model.state.name}'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Gauge(state: model.state, width: large ? 240 : 200),
        const SizedBox(height: 2),
        Text(
          model.word,
          key: const ValueKey('level-word'),
          style: unswitchText(
            wordSize,
            weight: 800,
            height: 1.1,
            letterSpacing: -1,
            color: early ? palette.secondaryInk : palette.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          model.action,
          key: const ValueKey('level-action'),
          textAlign: TextAlign.center,
          style: unswitchText(
            large ? 18 : 15,
            weight: 600,
            height: 1.4,
            color: palette.ink,
          ),
        ),
        SizedBox(height: large ? 20 : 12),
        if (large)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.gridline),
            ),
            child: figures,
          )
        else
          figures,
      ],
    );
  }
}

/// A half dial in three zones, calm to overloaded, with a needle on the
/// current one. No needle, and every zone faint, while it is too early.
class Gauge extends StatelessWidget {
  final LevelState state;
  final double width;

  const Gauge({super.key, required this.state, required this.width});

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    return Semantics(
      label: state == LevelState.early
          ? 'Gauge: too early to say'
          : 'Gauge: ${const LevelFormatter().word(state).toLowerCase()}, on a '
                'scale from calm to busy to overloaded',
      child: CustomPaint(
        size: Size(width, width * 164 / 300),
        painter: _GaugePainter(state: state, palette: palette),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final LevelState state;
  final UnswitchPalette palette;

  _GaugePainter({required this.state, required this.palette});

  /// Each zone's start and end, in degrees from the right, counter-clockwise.
  /// A round cap reaches half the stroke (10 of 110, about 5.2°) past each
  /// end, so 15° between zones leaves a clear gap of about 4.6°.
  static const _zones = [(175.0, 128.3), (113.3, 66.7), (51.7, 5.0)];

  static const _needle = {
    LevelState.calm: 150.0,
    LevelState.busy: 90.0,
    LevelState.overloaded: 30.0,
  };

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 300 × 164 frame, centre (150, 150), radius 110.
    final scale = size.width / 300;
    canvas.scale(scale);
    const centre = Offset(150, 150);
    final rect = Rect.fromCircle(center: centre, radius: 110);
    final levels = LoadLevel.values;
    final active = switch (state) {
      LevelState.early => -1,
      LevelState.calm => 0,
      LevelState.busy => 1,
      LevelState.overloaded => 2,
    };
    for (var i = 0; i < _zones.length; i++) {
      final (from, to) = _zones[i];
      final opacity = active < 0 ? 0.25 : (i == active ? 1.0 : 0.45);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20
        ..strokeCap = StrokeCap.round
        ..color = palette.levels[levels[i]]!.withValues(alpha: opacity);
      // Canvas angles run clockwise from the right.
      canvas.drawArc(
        rect,
        -from * math.pi / 180,
        (from - to) * math.pi / 180,
        false,
        paint,
      );
    }
    final hub = Paint()..color = active < 0 ? palette.baseline : palette.ink;
    final angle = _needle[state];
    if (angle != null) {
      final radians = angle * math.pi / 180;
      final tip = centre + Offset(math.cos(radians), -math.sin(radians)) * 84;
      canvas.drawLine(
        centre,
        tip,
        Paint()
          ..color = palette.ink
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(centre, 11, hub);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.state != state || old.palette != palette;
}

/// The three figures, one per row: number, label, meter, hint.
class FigureList extends StatelessWidget {
  final List<Figure> figures;
  final UnswitchPalette palette;
  final double numberSize;

  const FigureList({
    super.key,
    required this.figures,
    required this.palette,
    this.numberSize = 24,
  });

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, figure) in figures.indexed)
        _FigureRow(
          figure: figure,
          palette: palette,
          numberSize: numberSize,
          first: i == 0,
        ),
    ],
  );
}

class _FigureRow extends StatelessWidget {
  final Figure figure;
  final UnswitchPalette palette;
  final double numberSize;
  final bool first;

  const _FigureRow({
    required this.figure,
    required this.palette,
    required this.numberSize,
    required this.first,
  });

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      // The same inset on every row, so the tinted one lines up.
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              figure.value,
              style: unswitchText(
                numberSize,
                weight: 800,
                height: 1,
                color: palette.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The note goes under the label when both do not fit.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  children: [
                    Text(
                      figure.label,
                      style: unswitchText(13, weight: 600, color: palette.ink),
                    ),
                    if (figure.note != null)
                      Text(
                        figure.note!,
                        style: unswitchText(13, color: palette.secondaryInk),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                MeterBar(meter: figure.meter, hint: figure.hint),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 76,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: HintLabel(hint: figure.hint, text: figure.hintText),
            ),
          ),
        ],
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: figure.emphasized ? palette.tint : null,
        borderRadius: BorderRadius.circular(10),
        border: first || figure.emphasized
            ? null
            : Border(top: BorderSide(color: palette.gridline)),
      ),
      child: row,
    );
  }
}

/// ▲ a lot, or ✓ ok: a symbol and a word, never colour alone.
class HintLabel extends StatelessWidget {
  final FigureHint hint;
  final String text;

  const HintLabel({super.key, required this.hint, required this.text});

  @override
  Widget build(BuildContext context) {
    if (hint == FigureHint.none) return const SizedBox.shrink();
    final palette = UnswitchPalette.of(context);
    final color = hint == FigureHint.high ? palette.high : palette.ok;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          hint == FigureHint.high ? Icons.arrow_drop_up : Icons.check,
          size: hint == FigureHint.high ? 18 : 14,
          color: color,
        ),
        const SizedBox(width: 2),
        Text(text, style: unswitchText(12, weight: 600, color: color)),
      ],
    );
  }
}

/// A thin line filled up to the value, with a mark at each limit.
class MeterBar extends StatelessWidget {
  final Meter meter;
  final FigureHint hint;

  const MeterBar({super.key, required this.meter, required this.hint});

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    final fill = switch (hint) {
      FigureHint.high => palette.high,
      FigureHint.ok => palette.ok,
      FigureHint.none => palette.secondaryInk,
    };
    return ExcludeSemantics(
      child: CustomPaint(
        size: const Size(double.infinity, 10),
        painter: _MeterPainter(meter: meter, fill: fill, palette: palette),
      ),
    );
  }
}

class _MeterPainter extends CustomPainter {
  final Meter meter;
  final Color fill;
  final UnswitchPalette palette;

  _MeterPainter({
    required this.meter,
    required this.fill,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final track = RRect.fromLTRBR(0, 3, width, 7, const Radius.circular(2));
    canvas.drawRRect(track, Paint()..color = palette.baseline);
    final value = meter.value;
    if (value != null && value > 0) {
      final x = (value / meter.max).clamp(0.0, 1.0) * width;
      canvas.drawRRect(
        RRect.fromLTRBR(0, 3, x, 7, const Radius.circular(2)),
        Paint()..color = fill,
      );
    }
    final tick = Paint()..color = palette.ink;
    for (final at in meter.ticks) {
      final x = (at / meter.max).clamp(0.0, 1.0) * width;
      canvas.drawRect(Rect.fromLTWH(x - 0.75, 0, 1.5, 10), tick);
    }
  }

  @override
  bool shouldRepaint(_MeterPainter old) =>
      old.meter != meter || old.fill != fill || old.palette != palette;
}
