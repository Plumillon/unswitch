import 'package:unswitch_core/unswitch_core.dart';

/// The app's settings. Null fields are not known yet; [launchAtLogin] stays
/// null where the system does not support it.
class SettingsState {
  final bool? launchAtLogin;
  final LoadSettingsEntity? load;

  /// Each known agent, and whether it can show a chat warning directly.
  final Map<String, bool> warningAgents;

  const SettingsState({
    this.launchAtLogin,
    this.load,
    this.warningAgents = const {},
  });

  SettingsState copyWith({
    bool? launchAtLogin,
    LoadSettingsEntity? load,
    Map<String, bool>? warningAgents,
  }) => SettingsState(
    launchAtLogin: launchAtLogin ?? this.launchAtLogin,
    load: load ?? this.load,
    warningAgents: warningAgents ?? this.warningAgents,
  );
}
