import 'package:unswitch_core/unswitch_core.dart';

import '../notifiers/states/attention_state.dart';
import '../notifiers/states/settings_state.dart';

/// What a clickable line does.
enum MenuAction {
  toggleLaunchAtLogin,
  openDashboard,
  openHistory,
  openSettings,
}

/// The menu-bar glyph: nothing ready, something ready, or overloaded (which
/// wins: it is the one state worth seeing without opening the menu).
enum TrayGlyph { resting, ready, overloaded }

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

  bool get somethingReady => glyph == TrayGlyph.ready;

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

/// Calm wording on purpose: no counts in the menu bar, no timers, no red.
/// Pace figures come with the study that gives them meaning, and only once
/// there is enough of the day to say something.
class MenuFormatter {
  static const int _projectLength = 6;

  const MenuFormatter();

  MenuModel format(
    AttentionState state, [
    SettingsState settings = const SettingsState(),
  ]) {
    final sessions = state.queue?.sessions ?? const [];
    final launchAtLogin = settings.launchAtLogin;
    final overloaded = state.load?.level == LoadLevel.overloaded;
    return MenuModel(
      glyph: overloaded
          ? TrayGlyph.overloaded
          : sessions.isNotEmpty
          ? TrayGlyph.ready
          : TrayGlyph.resting,
      lines: [
        ..._ready(state.queue),
        const MenuLine.separator(),
        ..._load(state.load),
        ..._pace(state.pace),
        const MenuLine.separator(),
        if (launchAtLogin != null)
          MenuLine.toggle(
            'Open at login',
            action: MenuAction.toggleLaunchAtLogin,
            checked: launchAtLogin,
          ),
        const MenuLine.action('Dashboard…', action: MenuAction.openDashboard),
        const MenuLine.action('History…', action: MenuAction.openHistory),
        const MenuLine.action('Settings…', action: MenuAction.openSettings),
      ],
    );
  }

  List<MenuLine> _ready(WaitingQueueEntity? queue) {
    final sessions = queue?.sessions ?? const [];
    return [
      MenuLine(
        sessions.isEmpty ? 'Nothing needs you right now' : 'Ready when you are',
      ),
      for (final session in sessions) MenuLine(_session(session)),
      if (queue != null && queue.excludedAgents.isNotEmpty)
        MenuLine('Not followed: ${queue.excludedAgents.join(', ')}'),
    ];
  }

  String _session(WaitingSessionEntity session) {
    final project = session.project.length > _projectLength
        ? session.project.substring(0, _projectLength)
        : session.project;
    final reason = switch (session.reason) {
      WaitReason.needsInput => 'needs a decision',
      WaitReason.done => 'finished',
    };
    return '${session.agent} · $project · $reason';
  }

  List<MenuLine> _pace(PaceEntity? pace) {
    if (pace == null) return const [];
    return [
      const MenuLine('Your pace today'),
      ..._switches(pace),
      ?_decisions(pace.decisions),
      MenuLine(
        pace.openSessions == 1
            ? '1 session open'
            : '${pace.openSessions} sessions open',
      ),
      if (pace.moreSessionsThanUsual) ...const [
        MenuLine('3 at once was the most common setup in one study'),
        MenuLine('(Long et al., ParallelPilot, 2026)'),
      ],
    ];
  }

  /// The live load, with its reasons. Nothing before enough activity.
  List<MenuLine> _load(LoadEntity? load) {
    if (load == null || !load.isMeaningful) return const [];
    final rules = load.settings;
    final between = load.timeBetweenSwitches;
    return [
      MenuLine(
        'Load: ${switch (load.level) {
          LoadLevel.steady => 'steady',
          LoadLevel.stretched => 'stretched',
          LoadLevel.overloaded => 'overloaded',
        }}',
      ),
      if (load.signals.contains(LoadSignal.fastSwitching) && between != null)
        MenuLine(
          '${load.switches} switches in the last ${load.observed.inMinutes} min, '
          'one every ${between < const Duration(minutes: 2) ? '${between.inSeconds} s' : '${between.inMinutes} min'}',
        ),
      if (load.signals.contains(LoadSignal.noBreak))
        MenuLine(
          'No ${rules.breakMinutes}-minute break in ${rules.windowMinutes} min',
        ),
      if (load.signals.contains(LoadSignal.manySessions))
        MenuLine('${load.openSessions} sessions open at once'),
      if (load.level == LoadLevel.overloaded)
        const MenuLine('Slower is fine: agents can wait'),
      const MenuLine.separator(),
    ];
  }

  /// A plain count, by the person's choice: no study gives it a reference.
  MenuLine? _decisions(MetricResultEntity<int> decisions) {
    final count = decisions.value;
    if (count == null) return null;
    final without = decisions.excludedAgents.isEmpty
        ? ''
        : ' (without ${decisions.excludedAgents.join(', ')})';
    final label = switch (count) {
      0 => 'No decisions asked today',
      1 => '1 decision asked today',
      _ => '$count decisions asked today',
    };
    return MenuLine('$label$without');
  }

  List<MenuLine> _switches(PaceEntity pace) {
    if (!pace.isMeaningful) return const [MenuLine('Too early to tell')];
    final perHour = pace.switchesPerHour.value;
    if (perHour == null) return const [];
    final without = pace.switchesPerHour.excludedAgents.isEmpty
        ? ''
        : ' (without ${pace.switchesPerHour.excludedAgents.join(', ')})';
    final between = pace.timeBetweenSwitches;
    return [
      if (between == null)
        MenuLine('No switches between sessions$without')
      else
        MenuLine(
          '${perHour.round()} switches an hour, '
          'about one every ${between.inMinutes} min$without',
        ),
      if (pace.switchingFasterThanResuming) ...const [
        MenuLine('Getting back into a task takes 10 to 15 min'),
        MenuLine('(Parnin and Rugaber, 2011)'),
        MenuLine('Slower is fine: agents can wait'),
      ],
    ];
  }
}
