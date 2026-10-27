import 'package:flutter/material.dart';
import 'package:unswitch_core/unswitch_core.dart';

/// Colours from the validated data-viz reference palette: one blue hue,
/// ordinal by level (checked light and dark, all checks pass), and the
/// chart chrome. Never the status colours: no red, by design.
class UnswitchPalette {
  final Color surface;
  final Color page;
  final Color ink;
  final Color secondaryInk;
  final Color mutedInk;
  final Color gridline;
  final Color baseline;
  final Map<LoadLevel, Color> levels;

  const UnswitchPalette._({
    required this.surface,
    required this.page,
    required this.ink,
    required this.secondaryInk,
    required this.mutedInk,
    required this.gridline,
    required this.baseline,
    required this.levels,
  });

  static const light = UnswitchPalette._(
    surface: Color(0xFFFCFCFB),
    page: Color(0xFFF9F9F7),
    ink: Color(0xFF0B0B0B),
    secondaryInk: Color(0xFF52514E),
    mutedInk: Color(0xFF898781),
    gridline: Color(0xFFE1E0D9),
    baseline: Color(0xFFC3C2B7),
    levels: {
      LoadLevel.steady: Color(0xFF86B6EF),
      LoadLevel.stretched: Color(0xFF2A78D6),
      LoadLevel.overloaded: Color(0xFF104281),
    },
  );

  static const dark = UnswitchPalette._(
    surface: Color(0xFF1A1A19),
    page: Color(0xFF0D0D0D),
    ink: Color(0xFFFFFFFF),
    secondaryInk: Color(0xFFC3C2B7),
    mutedInk: Color(0xFF898781),
    gridline: Color(0xFF2C2C2A),
    baseline: Color(0xFF383835),
    levels: {
      LoadLevel.steady: Color(0xFF184F95),
      LoadLevel.stretched: Color(0xFF3987E5),
      LoadLevel.overloaded: Color(0xFF9EC5F4),
    },
  );

  static UnswitchPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
