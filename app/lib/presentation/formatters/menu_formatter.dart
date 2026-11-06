import '../notifiers/states/attention_state.dart';
import 'level_formatter.dart';
import '../notifiers/states/settings_state.dart';

/// What a clickable line does.
enum MenuAction {
  toggleLaunchAtLogin,
  openDashboard,
  openHistory,
  openSettings,
  openFeedback,
}

/// The menu-bar glyph: the same gauge as the panel, its needle on the level
/// (none while it is too early). It moves, never counts.
enum TrayGlyph { early, calm, busy, overloaded }

class MenuLine {
  final String label;
  final bool isSeparator;

  /// Null for an informative line, which is shown disabled.
  final MenuAction? action;

  /// Null for a line without a checkbox.
  final bool? checked;

  const MenuLine(this.label)
    : isSeparator = false,
      action = null,
      checked = null;

  const MenuLine.separator()
    : label = '',
      isSeparator = true,
      action = null,
      checked = null;

  const MenuLine.toggle(
    this.label, {
    required this.action,
    required this.checked,
  }) : isSeparator = false;

  const MenuLine.action(this.label, {required this.action})
    : isSeparator = false,
      checked = null;

  @override
  bool operator ==(Object other) =>
      other is MenuLine &&
      other.label == label &&
      other.isSeparator == isSeparator &&
      other.action == action &&
      other.checked == checked;

  @override
  int get hashCode => Object.hash(label, isSeparator, action, checked);
}

/// What the menu bar shows: a glyph state, and the lines of its menu.
class MenuModel {
  final TrayGlyph glyph;
  final List<MenuLine> lines;

  const MenuModel({required this.glyph, required this.lines});

  @override
  bool operator ==(Object other) =>
      other is MenuModel && other.glyph == glyph && _sameLines(other.lines);

  bool _sameLines(List<MenuLine> other) {
    if (other.length != lines.length) return false;
    for (var i = 0; i < lines.length; i++) {
      if (other[i] != lines[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(glyph, Object.hashAll(lines));
}

/// The right-click menu: plain ways in. The level and its figures are in the
/// panel, under a left click; the menu bar shows only the gauge.
class MenuFormatter {
  const MenuFormatter();

  MenuModel format(
    AttentionState state, [
    SettingsState settings = const SettingsState(),
  ]) {
    final launchAtLogin = settings.launchAtLogin;
    return MenuModel(
      glyph: switch (const LevelFormatter().state(state.load)) {
        LevelState.early => TrayGlyph.early,
        LevelState.calm => TrayGlyph.calm,
        LevelState.busy => TrayGlyph.busy,
        LevelState.overloaded => TrayGlyph.overloaded,
      },
      lines: [
        const MenuLine.action(
          'Open Unswitch',
          action: MenuAction.openDashboard,
        ),
        const MenuLine.action('History…', action: MenuAction.openHistory),
        const MenuLine.action('Settings…', action: MenuAction.openSettings),
        const MenuLine.action(
          'Send feedback…',
          action: MenuAction.openFeedback,
        ),
        if (launchAtLogin != null) ...[
          const MenuLine.separator(),
          MenuLine.toggle(
            'Open at login',
            action: MenuAction.toggleLaunchAtLogin,
            checked: launchAtLogin,
          ),
        ],
      ],
    );
  }
}
