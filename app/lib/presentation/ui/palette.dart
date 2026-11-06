import 'package:flutter/material.dart';
import 'package:unswitch_core/unswitch_core.dart';

/// The app's colours, light and dark (design round 6, "E1a"). Text passes
/// 4.5:1 on every surface it sits on. Levels use one blue hue, ordinal and
/// validated light and dark; [high] and [ok] are the figures' hints, always
/// with a symbol and a word, never colour alone. No red, by design.
class UnswitchPalette {
  /// Cards, the panel.
  final Color surface;

  /// The window's background.
  final Color page;

  /// Title bars, segmented controls' track.
  final Color bar;
  final Color segment;
  final Color ink;
  final Color secondaryInk;

  /// Kept apart from [secondaryInk] for the code's intent; same colour, so
  /// that every text passes contrast.
  final Color mutedInk;
  final Color gridline;

  /// Meter tracks.
  final Color baseline;

  /// The emphasised figure's background (the pause going on).
  final Color tint;
  final Color high;
  final Color ok;

  /// Main buttons.
  final Color accent;
  final Color onAccent;
  final Map<LoadLevel, Color> levels;

  const UnswitchPalette._({
    required this.surface,
    required this.page,
    required this.bar,
    required this.segment,
    required this.ink,
    required this.secondaryInk,
    required this.mutedInk,
    required this.gridline,
    required this.baseline,
    required this.tint,
    required this.high,
    required this.ok,
    required this.accent,
    required this.onAccent,
    required this.levels,
  });

  static const light = UnswitchPalette._(
    surface: Color(0xFFFFFFFF),
    page: Color(0xFFF6F7F9),
    bar: Color(0xFFEEF0F3),
    segment: Color(0xFFE1E4E8),
    ink: Color(0xFF111827),
    secondaryInk: Color(0xFF4B5563),
    mutedInk: Color(0xFF4B5563),
    gridline: Color(0xFFE5E7EB),
    baseline: Color(0xFFD1D5DB),
    tint: Color(0xFFEEF3FB),
    high: Color(0xFFA34A06),
    ok: Color(0xFF166534),
    accent: Color(0xFF1A4386),
    onAccent: Color(0xFFFFFFFF),
    levels: {
      LoadLevel.steady: Color(0xFF7FAEE8),
      LoadLevel.stretched: Color(0xFF3F7AD0),
      LoadLevel.overloaded: Color(0xFF1A4386),
    },
  );

  static const dark = UnswitchPalette._(
    surface: Color(0xFF16212E),
    page: Color(0xFF111A24),
    bar: Color(0xFF1A2533),
    segment: Color(0xFF243142),
    ink: Color(0xFFF3F4F6),
    secondaryInk: Color(0xFFA7B0BC),
    mutedInk: Color(0xFF9AA5B1),
    gridline: Color(0xFF2B3746),
    baseline: Color(0xFF3A4757),
    tint: Color(0xFF1F3047),
    high: Color(0xFFF5B454),
    ok: Color(0xFF5BD48A),
    accent: Color(0xFFB3D6FB),
    onAccent: Color(0xFF0B1118),
    levels: {
      LoadLevel.steady: Color(0xFF2E557F),
      LoadLevel.stretched: Color(0xFF5E9BE0),
      LoadLevel.overloaded: Color(0xFFB3D6FB),
    },
  );

  static UnswitchPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Text in the app's font. Manrope is a variable font: the weight is set on
/// its axis too, which a plain [FontWeight] does not do.
TextStyle unswitchText(
  double size, {
  required Color color,
  int weight = 400,
  double? height,
  double? letterSpacing,
}) => TextStyle(
  fontFamily: 'Manrope',
  fontSize: size,
  color: color,
  height: height,
  letterSpacing: letterSpacing,
  fontWeight: FontWeight.values[(weight ~/ 100 - 1).clamp(0, 8)],
  fontVariations: [FontVariation.weight(weight.toDouble())],
);
