/// The app's own settings. [launchAtLogin] is null until known, and stays
/// null where the system does not support it.
class SettingsState {
  final bool? launchAtLogin;

  const SettingsState({this.launchAtLogin});
}
